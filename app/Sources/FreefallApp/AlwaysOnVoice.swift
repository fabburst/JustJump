import Foundation
import FreefallClient
import Speech

/// Always-on local voice detector (VAD) + Apple on-device speech recognition.
/// Used when no cloud Live API key (GEMINI_API_KEY / OPENAI_API_KEY) is saved,
/// so subscription-based providers like `ChatGPT plan` work hands-free with
/// zero API key and zero push-to-talk.
final class AlwaysOnVoice {
    private let lock = NSLock()
    private let recognizer = AppleOnDeviceSpeech()

    // Tuning for 24 kHz mono PCM16, ~40 ms per chunk (1920 bytes)
    private let sampleRateBytesPerSec = 24_000 * 2
    private let startThreshold: Float = 0.022
    private let stopThreshold: Float = 0.015
    private let startChunksNeeded = 2
    private let silenceChunksToEnd = 25          // ~1.0 s of silence ends the phrase
    private let maxPreRollChunks = 8             // ~320 ms pre-roll so first word isn't clipped
    private let minUtteranceBytes = 24_000 * 2 * 4 / 10   // >= 0.4 s
    private let maxUtteranceBytes = 24_000 * 2 * 20       // <= 20 s safety cap

    private var active = false
    private var speaking = false
    private var transcribing = false
    private var consecutiveLoud = 0
    private var consecutiveQuiet = 0
    private var preRoll: [Data] = []
    private var buffer = Data()

    var localeProvider: () -> Locale = { Locale(identifier: "fr-FR") }
    var isExternalBusy: () -> Bool = { false }
    var onStatus: ((String) -> Void)?
    var onCommand: ((String) -> Void)?

    func start() async -> Bool {
        let allowed = await recognizer.authorize()
        lock.lock()
        active = allowed
        resetBuffersLocked()
        lock.unlock()
        if allowed {
            notify(L10n.tr("Écoute locale active (sans clé API)", "Local listening active (no API key)"))
        } else {
            notify(L10n.tr("Reconnaissance vocale macOS refusée", "macOS Speech Recognition denied"))
        }
        return allowed
    }

    func stop() {
        lock.lock()
        active = false
        resetBuffersLocked()
        lock.unlock()
    }

    func feed(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        var finishedUtterance: Data?

        lock.lock()
        guard active, !transcribing else {
            lock.unlock()
            return
        }
        if isExternalBusy() {
            resetBuffersLocked()
            lock.unlock()
            return
        }

        let rms = Self.rmsLevel(of: chunk)

        if !speaking {
            preRoll.append(chunk)
            if preRoll.count > maxPreRollChunks { preRoll.removeFirst() }
            if rms >= startThreshold {
                consecutiveLoud += 1
                if consecutiveLoud >= startChunksNeeded {
                    speaking = true
                    consecutiveQuiet = 0
                    buffer.removeAll(keepingCapacity: true)
                    for pre in preRoll { buffer.append(pre) }
                    preRoll.removeAll()
                    notify(L10n.tr("Je t'écoute…", "Hearing you…"))
                }
            } else {
                consecutiveLoud = 0
            }
        } else {
            buffer.append(chunk)
            if rms < stopThreshold {
                consecutiveQuiet += 1
            } else {
                consecutiveQuiet = 0
            }
            if consecutiveQuiet >= silenceChunksToEnd || buffer.count >= maxUtteranceBytes {
                if buffer.count >= minUtteranceBytes {
                    finishedUtterance = buffer
                    transcribing = true
                }
                speaking = false
                consecutiveLoud = 0
                consecutiveQuiet = 0
                buffer.removeAll(keepingCapacity: true)
            }
        }
        lock.unlock()

        if let pcm = finishedUtterance {
            transcribeUtterance(pcm)
        }
    }

    private func transcribeUtterance(_ pcm: Data) {
        let preferred = localeProvider()
        let fallback = Locale(identifier: L10n.isEnglish ? "en-US" : "fr-FR")
        let locale: Locale
        if recognizer.supportsOnDevice(preferred) {
            locale = preferred
        } else if recognizer.supportsOnDevice(fallback) {
            locale = fallback
        } else {
            locale = Locale.current
        }

        notify(L10n.tr("Transcription locale…", "Transcribing locally…"))
        Task { [weak self] in
            guard let self else { return }
            do {
                let text = try await self.recognizer.transcribe(pcm, locale: locale)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                self.lock.lock()
                let stillActive = self.active
                self.transcribing = false
                self.lock.unlock()
                guard stillActive else { return }
                if !text.isEmpty {
                    let preview = text.count > 42 ? String(text.prefix(42)) + "…" : text
                    self.notify(L10n.tr("Entendu : « \(preview) »", "Heard: \"\(preview)\""))
                    DispatchQueue.main.async { self.onCommand?(text) }
                } else {
                    self.notify(L10n.tr("Écoute locale active", "Local listening active"))
                }
            } catch {
                self.lock.lock()
                let stillActive = self.active
                self.transcribing = false
                self.lock.unlock()
                if stillActive {
                    self.notify(L10n.tr("Rien compris — parle à nouveau", "Didn't catch that — speak again"))
                }
            }
        }
    }

    private func resetBuffersLocked() {
        speaking = false
        transcribing = false
        consecutiveLoud = 0
        consecutiveQuiet = 0
        preRoll.removeAll()
        buffer.removeAll(keepingCapacity: true)
    }

    private func notify(_ text: String) {
        DispatchQueue.main.async { [weak self] in self?.onStatus?(text) }
    }

    private static func rmsLevel(of pcm: Data) -> Float {
        let count = pcm.count / 2
        guard count > 0 else { return 0 }
        var sum: Float = 0
        pcm.withUnsafeBytes { raw in
            for i in 0..<count {
                let s = Int16(littleEndian: raw.loadUnaligned(fromByteOffset: i * 2, as: Int16.self))
                let f = Float(s) / 32768.0
                sum += f * f
            }
        }
        return (sum / Float(count)).squareRoot()
    }
}
