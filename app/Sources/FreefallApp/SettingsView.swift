import FreefallClient
import FreefallCore
import SwiftUI

/// Réglages simplifiés : 2 onglets bilingues FR / EN (Connexions et Général).
struct SettingsView: View {
    enum Pane: String, CaseIterable, Identifiable {
        case connections, general
        var id: String { rawValue }
        var title: String {
            switch self {
            case .connections: return L10n.tr("Connexions", "Connections")
            case .general: return L10n.tr("Général", "General")
            }
        }
        var icon: (String, Color) {
            switch self {
            case .connections: return ("link", P.sky)
            case .general: return ("gearshape.fill", .gray)
            }
        }
    }

    @ObservedObject var state: AppState
    @ViewState var pane: Pane? = .connections
    @StateObject var mic = MicrophonePermission()
    @ViewState var microphoneList: [AudioInputDevice] = []
    @ViewState var keyDraft = KeychainDraft()
    @ViewState var keyAccount = "GEMINI_API_KEY"
    @ViewState var launchAtLogin = false
    @ViewState var launchNote: String?

    private func t(_ fr: String, _ en: String) -> String { L10n.tr(fr, en) }

    var body: some View {
        let _ = state.appLanguage // force SwiftUI redraw on language switch
        NavigationSplitView {
            List(Pane.allCases, selection: $pane) { p in
                Label {
                    Text(p.title).font(T.body)
                } icon: {
                    Image(systemName: p.icon.0).font(.system(size: 10, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(RoundedRectangle(cornerRadius: 5).fill(p.icon.1.opacity(0.85)))
                }
                .tag(p)
            }
            .navigationSplitViewColumnWidth(160)
        } detail: {
            Group {
                switch pane ?? .connections {
                case .connections: connections
                case .general: general
                }
            }
            .formStyle(.grouped)
            .toggleStyle(CanopySwitch())
            .safeAreaInset(edge: .top, spacing: 0) {
                Text((pane ?? .connections).title).font(T.title).foregroundStyle(P.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20).padding(.top, 14)
            }
        }
        .tint(P.canopy)
        .frame(width: 660, height: 520)
    }

    // MARK: - Connexions / Connections

    var connections: some View {
        Form {
            brainSection
            liveSection
            apiKeysSection
            microphoneSection
            permissionsSection
        }
        .onAppear { microphoneList = state.microphones.inputDevices() }
    }

    var brainSection: some View {
        Section(header: FormHeader(t("Cerveau & modèle", "Brain & model"))) {
            LabeledContent(t("Cerveau", "Brain")) {
                HStack(spacing: 8) {
                    statusDot
                    TextField("", text: $state.brainURL).font(T.mono).textFieldStyle(.roundedBorder).frame(width: 220)
                    if case .unreachable = state.status { Button(t("Réessayer", "Retry")) { state.connect() } }
                }
            }
            if let note = state.brainNote {
                Text(note).font(T.callout).foregroundStyle(P.ink2).textSelection(.enabled)
            }
            Toggle(isOn: $state.autoStartBrain) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t("Démarrer le cerveau automatiquement", "Start brain automatically"))
                    Text(t("Lance le moteur local automatiquement si aucun serveur ne répond.",
                           "Automatically starts the local engine when no server responds."))
                        .font(T.callout).foregroundStyle(P.ink2)
                }
            }
            LabeledContent(t("Fournisseur & modèle", "Provider & model")) {
                HStack {
                    Picker("", selection: Binding(get: { state.provider }, set: { name in
                        state.provider = name
                        state.model = ModelChoice.preselectedModel(provider: name)
                        state.brainSettingsChanged()
                    })) {
                        ForEach(BrainLaunch.providers, id: \.name) { Text($0.name).tag($0.name) }
                    }.labelsHidden().frame(width: 110)
                    TextField("", text: $state.model).font(T.mono).textFieldStyle(.roundedBorder).frame(width: 140)
                        .onSubmit { state.brainSettingsChanged() }
                }
            }
            ModelPicksNote(provider: state.provider, model: state.model)
            ChatGPTPlanRow(state: state)
        }
    }

    var liveSection: some View {
        Section(header: FormHeader(t("Mode Live (écoute permanente)", "Live mode (always-on)"))) {
            Picker(t("Moteur Live", "Live engine"), selection: Binding(
                get: { state.liveProvider.lowercased().hasPrefix("openai") ? "openai-realtime:gpt-realtime" : "gemini-live:gemini-live-1" },
                set: { newValue in
                    state.liveProvider = newValue
                    if state.live {
                        state.setLive(false)
                        state.setLive(true)
                    }
                }
            )) {
                Text("Gemini Live").tag("gemini-live:gemini-live-1")
                Text("OpenAI Realtime").tag("openai-realtime:gpt-realtime")
            }
            Picker(t("Langue parlée", "Spoken language"), selection: Binding(get: { state.voiceLanguage }, set: { code in
                state.voiceLanguage = code
                state.brainSettingsChanged()
            })) {
                ForEach(BrainLaunch.Voice.languages, id: \.code) { Text($0.name).tag($0.code) }
            }
        }
    }

    var apiKeysSection: some View {
        Section(header: FormHeader(t("Clés API (Trousseau macOS)", "API keys (macOS Keychain)"))) {
            Picker(t("Clé", "Key"), selection: $keyAccount) {
                ForEach(BrainLaunch.keyAccounts, id: \.self) { Text($0).font(T.mono) }
            }
            .onChange(of: keyAccount) { _, _ in
                keyDraft = KeychainDraft()
            }
            if KeychainStore.has(account: keyAccount) && !keyDraft.replacing {
                LabeledContent(t("Enregistrée dans le Trousseau", "Saved in Keychain")) {
                    Button(t("Remplacer", "Replace")) { keyDraft.beginReplacement() }
                }
            } else {
                HStack {
                    SecureField(t("Coller la clé API", "Paste API key"), text: $keyDraft.value)
                    Button(t("Enregistrer", "Save")) {
                        if keyDraft.save(using: { KeychainStore.save($0, account: keyAccount) }) {
                            state.keySaved(account: keyAccount)
                        }
                    }.disabled(!keyDraft.canSave)
                }
            }
            if keyDraft.saveFailed {
                Text(t("Impossible d'enregistrer dans le Trousseau. Réessaie.",
                       "Could not save to Keychain. Please try again.")).foregroundStyle(.red)
            }
            Text(t("Les clés restent dans le Trousseau macOS et sont transmises uniquement au cerveau local.",
                   "Keys stay in your macOS Keychain and are passed only to the local brain."))
                .font(T.callout).foregroundStyle(P.ink2)
        }
    }

    var microphoneSection: some View {
        Section(header: FormHeader("Microphone")) {
            Picker(t("Micro", "Mic"), selection: Binding(get: { state.companion.microphoneUID ?? "" },
                                                         set: { state.companion.microphoneUID = $0.isEmpty ? nil : $0 })) {
                Text(t("Système par défaut", "System default")).tag("")
                ForEach(microphoneList) { Text($0.name).tag($0.uid) }
                if let uid = state.companion.microphoneUID, MicrophoneChoice.resolve(uid: uid, in: microphoneList) == nil {
                    Text(t("Débranché (système par défaut)", "Unplugged (system default)")).tag(uid)
                }
            }
        }
    }

    var permissionsSection: some View {
        Section(header: FormHeader(t("Autorisations macOS", "macOS permissions"))) {
            let granted = state.currentPermissions()
            permissionRow(t("Enregistrement de l'écran", "Screen Recording"), granted.screenRecordingWorks) {
                PermissionsModel.open("Privacy_ScreenCapture")
            }
            permissionRow(ControlPermission.name(), granted.accessibility) {
                PermissionsModel.open("Privacy_Accessibility")
            }
            if let note = ControlPermission.note() {
                Text(note).font(T.callout).foregroundStyle(P.ink2)
            }
            if let stale = InputReadiness.staleGrantNote(granted) {
                Text(stale).font(T.callout).foregroundStyle(P.ink2)
            }
            permissionRow("Microphone", mic.status == .authorized,
                          button: mic.status == .notDetermined ? t("Autoriser", "Allow") : t("Ouvrir", "Open")) {
                Task { await mic.resolve { PermissionsModel.open("Privacy_Microphone") } }
            }
            .disabled(mic.requesting)
            .onAppear { mic.refresh() }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                mic.refresh()
            }
        }
    }

    var statusDot: some View {
        let (text, color): (String, Color) = {
            switch state.status {
            case .connected: return (t("Connecté", "Connected"), P.landed)
            case .connecting: return (t("Connexion…", "Connecting…"), P.hold)
            case .unreachable: return (t("Injoignable", "Unreachable"), P.cutaway)
            case .off: return (t("Déconnecté", "Disconnected"), P.ink3)
            }
        }()
        return HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).font(T.caption).foregroundStyle(P.ink2)
        }
    }

    /// Running apps for Private mode picker.
    static func appChoices(_ saved: String) -> [String] {
        var apps = AppState.shareableApps()
        if !saved.isEmpty, !apps.contains(saved) { apps.insert(saved, at: 0) }
        return apps
    }

    func permissionRow(_ name: String, _ ok: Bool, button: String? = nil, action: @escaping () -> Void) -> some View {
        LabeledContent(name) {
            HStack {
                Image(systemName: ok ? "checkmark.circle.fill" : "circle").foregroundStyle(ok ? P.landed : P.ink3)
                Button(button ?? t("Ouvrir", "Open"), action: action)
            }
        }
    }

    // MARK: - Général / General

    var general: some View {
        Form {
            Section(header: FormHeader(t("Langue / Language", "Language / Langue"))) {
                Picker(t("Langue de l'app", "App language"), selection: $state.appLanguage) {
                    Text("Français").tag("fr")
                    Text("English").tag("en")
                }
                .pickerStyle(.segmented)
            }

            Section(header: FormHeader(t("Raccourcis", "Shortcuts"))) {
                LabeledContent(t("Muet / Activer l'écoute", "Mute / Unmute listening")) {
                    ShortcutRecorder(current: state.companion.talk, others: [state.companion.stop, state.companion.open],
                                     clearable: false) { s in
                        if let s { state.companion.talk = s }
                    }
                }
                LabeledContent(t("Ouvrir la fenêtre", "Open popover")) {
                    ShortcutRecorder(current: state.companion.open, others: [state.companion.talk, state.companion.stop],
                                     clearable: true) { s in
                        state.companion.open = s
                    }
                }
                LabeledContent(t("Arrêt d'urgence", "Emergency stop")) { Keycap(text: "Esc Esc") }
                if let note = state.shortcutNote { Text(note).font(T.callout).foregroundStyle(P.cutaway) }
                Text(t("Un appui sur le raccourci coupe ou réactive le micro instantanément (pas de push-to-talk). Esc deux fois arrête toujours toute action en cours.",
                       "Press the shortcut once to mute or unmute the mic (no push-to-talk). Press Esc twice anytime to stop everything."))
                    .font(T.callout).foregroundStyle(P.ink2)
                if state.companion.talk != .defaultTalk {
                    Button(t("Rétablir ⌃Space", "Restore ⌃Space")) { state.companion.talk = .defaultTalk }.buttonStyle(LinkButton())
                }
            }

            Section(header: FormHeader(t("Comportement & sécurité", "Behavior & safety"))) {
                Toggle(isOn: $state.confirmRisky) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(t("Demander avant d'envoyer, supprimer ou payer", "Ask before sending, deleting, or paying"))
                        Text(t("Désactivé : demande uniquement avant de quitter une app ou fermer un onglet.",
                               "Off: asks only before quitting an app or closing a tab."))
                            .font(T.callout).foregroundStyle(P.ink2)
                    }
                }
                LabeledContent(t("Mode d'exécution", "Execution mode")) {
                    ModeSegments(mode: $state.mode, driveAllowed: state.driveConsent).frame(width: 280)
                }
                Toggle(t("Ouvrir JustJump au démarrage du Mac", "Open JustJump at login"), isOn: Binding(get: { launchAtLogin }, set: { on in
                    state.loginItem.set(on)
                    launchAtLogin = state.loginItem.isOn
                    launchNote = state.loginItem.note
                }))
                if let launchNote { Text(launchNote).font(T.callout).foregroundStyle(P.ink2) }
            }

            Section(header: FormHeader(t("Assistant & à propos", "Setup & about"))) {
                LabeledContent("Version") {
                    Text("JustJump \(Freefall.version)").font(T.mono).foregroundStyle(P.ink2)
                }
                LabeledContent(t("Configuration", "Onboarding")) {
                    Button(t("Relancer l'assistant d'accueil", "Run onboarding again")) { state.runOnboarding() }
                }
            }
        }
        .onAppear {
            launchAtLogin = state.loginItem.isOn
            launchNote = state.loginItem.note
        }
    }
}
