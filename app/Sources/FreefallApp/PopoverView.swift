import FreefallClient
import FreefallCore
import SwiftUI

/// Menu-bar popover simplifié : écoute permanente Live avec bouton Muet / raccourci (FR / EN).
struct PopoverView: View {
    @ObservedObject var state: AppState
    var openSettings: () -> Void = {}
    var openHistory: () -> Void = {}
    /// Hauteur maximale sur l'écran où la boîte s'ouvre (`CommandBox.maxHeight`).
    var maximumHeight: CGFloat?
    @ViewState private var activityHeight: CGFloat = 0
    @FocusState var askFocused: Bool

    private func t(_ fr: String, _ en: String) -> String { L10n.tr(fr, en) }

    func makeController() -> NSHostingController<PopoverView> {
        let host = NSHostingController(rootView: self)
        host.sizingOptions = [.preferredContentSize]
        host.view.setFrameSize(host.preferredContentSize)
        return host
    }

    var body: some View {
        let _ = state.appLanguage // force SwiftUI redraw on language switch
        VStack(spacing: 0) {
            header.padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 10)
            if let note = state.brainNote, state.status != .connected {
                brainProblem(note).padding(.horizontal, 14).padding(.bottom, 10)
            }
            if let offer = state.modelOffer {
                modelOffer(offer).padding(.horizontal, 14).padding(.bottom, 10)
            }
            liveCard.padding(.horizontal, 14).padding(.bottom, 10)
            askField.padding(.horizontal, 14).padding(.bottom, 10)
            if let note = state.talkMovedNote ?? state.shortcutNote {
                shortcutNotice(note, dismissable: state.talkMovedNote != nil)
                    .padding(.horizontal, 14).padding(.bottom, 8)
            }
            if maximumHeight != nil {
                ScrollView {
                    activity.onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { activityHeight = $0 }
                }
                .frame(idealHeight: activityHeight, maxHeight: activityHeight)
                .scrollBounceBehavior(.basedOnSize)
            } else {
                activity
            }
            Divider().overlay(P.hairline)
            footer.padding(.horizontal, 14).padding(.vertical, 9)
        }
        .frame(width: 340)
        .frame(maxHeight: maximumHeight)
        .fixedSize(horizontal: false, vertical: true)
        .background(P.surface.opacity(Theme.Accessibility.reduceTransparency ? 1 : 0))
    }

    private var activity: some View {
        VStack(spacing: 0) {
            if let a = state.answer {
                Divider().overlay(P.hairline)
                answerCard(a).padding(14)
            }
            if let cur = state.current {
                Divider().overlay(P.hairline)
                now(cur).padding(14)
            }
        }
    }

    var statusText: (String, Color) {
        switch state.status {
        case .off: return (t("Déconnecté", "Disconnected"), P.ink3)
        case .connecting: return (t("Connexion…", "Connecting…"), P.hold)
        case .unreachable: return (t("Injoignable", "Unreachable"), P.cutaway)
        case .connected:
            if state.live { return (t("En écoute", "Listening"), P.canopy) }
            if state.liveMuted { return (t("Muet", "Muted"), P.ink3) }
            let s = state.menuBarActivity.displayLabel
            return s == .idle ? (t("Prêt", "Ready"), P.landed) : (localizedActivity(s), s.dot)
        }
    }

    private func localizedActivity(_ s: BuddyState) -> String {
        switch s {
        case .idle: return t("Prêt", "Ready")
        case .listening: return t("En écoute", "Listening")
        case .thinking: return t("Réflexion", "Thinking")
        case .waiting: return t("En attente", "Waiting")
        default: return s.word
        }
    }

    func brainProblem(_ note: String) -> some View {
        let failed: Bool = { if case .unreachable = state.status { return true }; return false }()
        return HStack(alignment: .top, spacing: 8) {
            if failed {
                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11)).foregroundStyle(P.cutaway)
            } else {
                ProgressView().controlSize(.mini)
            }
            Text(note).font(T.callout).foregroundStyle(P.ink2).fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            Spacer(minLength: 0)
            if failed { Button(t("Réessayer", "Retry")) { state.connect() }.buttonStyle(LinkButton()) }
        }
        .accessibilityElement(children: .combine)
    }

    func modelOffer(_ offer: ModelChoice.Offer) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 11)).foregroundStyle(P.hold)
                Text(offer.note).font(T.callout).foregroundStyle(P.ink).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: 10) {
                Button(offer.title) { if !state.acceptModelOffer() { openSettings() } }.buttonStyle(PrimaryButton())
                if offer.provider != nil {
                    Button(t("Autres modèles", "Other models")) { openSettings() }.buttonStyle(LinkButton())
                }
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceSunken))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(P.hold.opacity(0.6), lineWidth: 1))
        .onAppear { if state.chatgptSignIn == .unchecked { state.checkChatGPTPlan() } }
    }

    var header: some View {
        HStack(spacing: 8) {
            DropMark(size: 16)
            Text("JustJump").font(T.headline).foregroundStyle(P.ink)
            Spacer()
            HStack(spacing: 5) {
                Circle().fill(statusText.1).frame(width: 6, height: 6)
                Text(statusText.0).font(T.caption).foregroundStyle(P.ink2)
            }
            .accessibilityElement(children: .combine)
            Button(action: openSettings) {
                Image(systemName: "gearshape").font(.system(size: 13)).foregroundStyle(P.ink2).frame(width: 24, height: 24)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(t("Réglages", "Settings"))
        }
    }

    var liveCard: some View {
        let isActive = state.live
        return HStack(spacing: 10) {
            Button { state.toggleLiveMute() } label: {
                ZStack {
                    Circle().fill(isActive ? P.canopy : P.surface)
                    Circle().stroke(isActive ? Color.clear : P.hairlineStrong, lineWidth: 1)
                    Image(systemName: isActive ? "mic.fill" : "mic.slash.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isActive ? .white : P.ink2)
                }
                .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isActive ? t("Couper le micro (Muet)", "Mute microphone") : t("Activer l'écoute Live", "Resume Live listening"))

            VStack(alignment: .leading, spacing: 2) {
                Text(isActive ? t("Écoute en direct active", "Live listening active") : t("Micro en pause (Muet)", "Microphone muted"))
                    .font(T.headline).foregroundStyle(P.ink)
                if isActive, let detail = state.liveDetail, !detail.isEmpty {
                    Text(detail).font(T.caption).foregroundStyle(P.canopy).lineLimit(1)
                }
                HStack(spacing: 5) {
                    Text(isActive ? t("Parle, j'exécute.", "Speak, it acts.") : t("Raccourci :", "Shortcut:"))
                        .font(T.caption).foregroundStyle(P.ink2)
                    Keycap(text: state.companion.talk.display)
                    if isActive {
                        Text(t("pour muet", "to mute")).font(T.caption).foregroundStyle(P.ink3)
                    }
                }
            }

            Spacer(minLength: 0)

            Toggle("", isOn: Binding(get: { state.live }, set: { state.setLive($0) }))
                .toggleStyle(.switch).controlSize(.regular).labelsHidden()
                .accessibilityLabel(t("Mode Live permanent", "Always-on Live mode"))
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(isActive ? P.canopy.opacity(0.08) : P.surfaceSunken))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card).stroke(isActive ? P.canopy.opacity(0.45) : P.hairline, lineWidth: 1))
    }

    var askField: some View {
        HStack(spacing: 8) {
            Image(systemName: "text.cursor").font(.system(size: 11)).foregroundStyle(P.ink3)
            TextField(t("Écrire une demande…", "Type a request…"), text: $state.draft)
                .textFieldStyle(.plain)
                .font(T.body)
                .foregroundStyle(P.ink)
                .focused($askFocused)
                .onSubmit { state.ask(state.draft) }
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.field).fill(P.surfaceSunken))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.field).stroke(askFocused ? P.canopy.opacity(0.6) : P.hairline, lineWidth: askFocused ? 1.5 : 0.5))
    }

    func shortcutNotice(_ note: String, dismissable: Bool) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "keyboard").font(.system(size: 10)).foregroundStyle(P.hold)
            Text(note).font(T.caption).foregroundStyle(P.ink2).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if dismissable {
                Button("OK") { state.talkMovedNote = nil }.buttonStyle(LinkButton())
            } else {
                Button(t("Changer", "Change")) { openSettings() }.buttonStyle(LinkButton())
            }
        }
    }

    func answerCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(text: state.answerIsProblem ? t("Problème", "Issue") : t("Réponse", "Answer"),
                          trailing: AnyView(Button(t("Fermer", "Dismiss")) { state.answer = nil }.buttonStyle(LinkButton())))
            Text(text).font(T.body).foregroundStyle(P.ink).lineLimit(6).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 8) {
                Button(t("Copier", "Copy")) { state.copyAnswer() }.buttonStyle(SecondaryButton())
                if !state.answerIsProblem {
                    Button(t("Insérer", "Insert")) { state.insertAnswer() }.buttonStyle(SecondaryButton())
                }
                Spacer()
                if let note = state.answerNote { Text(note).font(T.caption).foregroundStyle(P.ink2) }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceSunken))
    }

    func now(_ task: TaskRecord) -> some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { ctx in
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(text: t("En cours", "Now"))
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(task.title).font(T.headline).foregroundStyle(P.ink).lineLimit(1)
                        Spacer()
                        Text(elapsed(task.duration)).font(T.mono.monospacedDigit()).foregroundStyle(P.ink2)
                        Button { state.stop() } label: {
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 1.5).fill(P.cutaway).frame(width: 7, height: 7)
                                Text(t("Arrêter", "Stop")).font(T.label).foregroundStyle(P.ink)
                            }
                            .padding(.horizontal, 7).frame(height: 22)
                            .background(Capsule().fill(P.surface))
                            .overlay(Capsule().stroke(P.hairlineStrong, lineWidth: 0.5))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(t("Arrêter la tâche", "Stop task"))
                    }
                    .padding(.bottom, 8)
                    ZStack(alignment: .topLeading) {
                        Rectangle().fill(P.hairlineStrong).frame(width: 1).padding(.leading, 7.5).padding(.vertical, 8)
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(task.steps) { s in
                                stepRow(s, time: ctx.date.timeIntervalSinceReferenceDate)
                                    .transition(.move(edge: .top).combined(with: .opacity))
                            }
                        }
                    }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.card).fill(P.surfaceSunken))
                .animation(Theme.Motion.soft, value: task.steps)
            }
        }
    }

    func stepRow(_ s: Step, time: Double) -> some View {
        HStack(spacing: 8) {
            StepGlyph(status: s.status, time: time).background(Circle().fill(P.surfaceSunken))
            Text(s.text).font(s.status == .active || s.status == .waiting ? T.headline : T.body)
                .foregroundStyle(s.status == .todo ? P.ink3 : P.ink).lineLimit(1)
            Spacer()
            if s.status == .waiting {
                Text(t("dans \(state.countdown) s", "in \(state.countdown) s")).font(T.mono).foregroundStyle(P.hold)
            } else if s.totalMs > 0 {
                Text(String(format: "%.1f s", s.totalMs / 1000)).font(T.mono.monospacedDigit()).foregroundStyle(P.ink3)
            }
        }
        .frame(height: 24)
        .accessibilityElement(children: .combine)
    }

    var footer: some View {
        HStack(spacing: 14) {
            Button(t("Historique", "History"), action: openHistory).buttonStyle(LinkButton())
            Button(t("Réglages", "Settings"), action: openSettings).buttonStyle(LinkButton())
            Spacer()
            Button(t("Quitter", "Quit")) { NSApp.terminate(nil) }.buttonStyle(LinkButton())
        }
    }

    func elapsed(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
}
