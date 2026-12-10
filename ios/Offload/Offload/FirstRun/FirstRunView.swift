import SwiftUI
import UIKit
import OffloadKit

/// Feeling (docs/handoff/first_run_native.md §1): he arrives tense and leaves lighter. Something small wakes for him,
/// shows once what it does, takes a name and a room; then he says one thing and sees it held. One short line per
/// moment, no praise, every no easy. These are the first run's own screens; steps 5, 7 and 9 are the app itself.

/// Steps 1 to 4 on the void: asleep, waking, the show, a name.
struct FirstRunVoid: View {
    @Environment(AppModel.self) private var model
    @Environment(\.world) private var world
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private enum Moment: Equatable { case asleep, waking, show(Int), name }
    @State private var moment: Moment = .asleep
    @State private var name = ""
    @FocusState private var nameFocused: Bool

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height, d = BotView.diameter
            let centre = CGPoint(x: w / 2, y: h / 2), up = CGPoint(x: w / 2, y: h * NativeChoices.FirstRun.botUp + d / 2)
            ZStack {
                world.palette.ink.color.ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { touchedElsewhere() }
                switch moment {
                case .asleep, .waking:
                    bot(at: centre, mood: moment == .asleep ? .asleep : .idle)
                    if moment == .waking {
                        Text(String(localized: "firstRun.wake")).modifier(TextRoleModifier(role: Tokens.Text.stageLyricCurrent))
                            .foregroundStyle(world.palette.fg.color)
                            .position(x: centre.x, y: centre.y + d / 2 + 48)
                            .transition(.opacity)
                            .accessibilityIdentifier("firstRun.wake")
                    }
                case .show(let beat):
                    FirstRunShow(beat: beat, size: g.size, reduceMotion: reduceMotion)
                    skip
                case .name:
                    bot(at: up, mood: .attend)
                    nameStep(top: up.y + d / 2 + 20, width: w)
                }
            }
        }
        .ignoresSafeArea(.keyboard)
        .onAppear { if model.firstRun == .name { moment = .name } }
        .task(id: moment) { await run(moment) }
        .animation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.scene), value: moment)
    }

    @ViewBuilder private func bot(at p: CGPoint, mood: BotMood) -> some View {
        BotView(mood: mood)
            .position(p)
            .accessibilityElement()
            .accessibilityLabel(moment == .asleep ? String(localized: "firstRun.asleep.label") : "")
            .accessibilityHint(moment == .asleep ? String(localized: "firstRun.asleep.hint") : "")
            .accessibilityAddTraits(moment == .asleep ? .isButton : [])
            .accessibilityHidden(moment != .asleep)
            .accessibilityIdentifier(moment == .asleep ? "firstRun.asleep" : "firstRun.bot")
            .pressTap { touchedBot() }
    }

    private var skip: some View {
        VStack {
            HStack {
                Spacer()
                // Readable, in the second tone, on a 44 pt target (lead, 12-10).
                Text(String(localized: "firstRun.skip")).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                    .foregroundStyle(world.palette.fg2.color)
                    .frame(minWidth: 44, minHeight: 44)
                    .padding(.horizontal, Tokens.Space.gutter - 8)
                    .padding(.top, 4)
                    .contentShape(Rectangle())
                    .pressTap { toName() }
                    .accessibilityIdentifier("firstRun.skip")
            }
            Spacer()
        }
    }

    private func nameStep(top: CGFloat, width: CGFloat) -> some View {
        VStack(spacing: 28) {
            Text(String(localized: "firstRun.name.ask")).modifier(TextRoleModifier(role: Tokens.Text.stageSay))
                .foregroundStyle(world.palette.fg.color)
                .accessibilityIdentifier("firstRun.name.ask")
            VStack(spacing: 6) {
                TextField("", text: $name)
                    .modifier(TextRoleModifier(role: Tokens.Text.stageSay))
                    .foregroundStyle(world.palette.fg.color)
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.return)   // not .done: system blue (walk W6)
                    .focused($nameFocused)
                    .onSubmit(saveName)
                    .onChange(of: name) { if name.count > NativeChoices.FirstRun.nameLimit { name = String(name.prefix(NativeChoices.FirstRun.nameLimit)) } }
                    .accessibilityLabel(String(localized: "firstRun.name.ask"))
                    .accessibilityIdentifier("firstRun.name.field")
                Rectangle().fill(world.palette.line2.color).frame(height: 1)   // the writing line: a hairline, not a box
            }
            .frame(width: min(width - Tokens.Space.gutter * 4, 260))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, top)
        .frame(maxHeight: .infinity, alignment: .top)
        .onAppear { nameFocused = true }
    }

    // MARK: Flow

    private func touchedBot() {
        switch moment {
        case .asleep: moment = .waking   // pressTap already gave the selection haptic (§85)
        case .waking: moment = .show(0)
        case .show: toName()
        case .name: break
        }
    }

    /// Asleep, a touch anywhere else does nothing (it wakes at a touch on the bot only); waking and the show move on.
    private func touchedElsewhere() {
        switch moment {
        case .waking: moment = .show(0)
        case .show: toName()
        default: break
        }
    }

    private func toName() {
        guard moment != .name else { return }
        moment = .name
        model.advanceFirstRun(to: .name)
    }

    private func run(_ m: Moment) async {
        switch m {
        case .asleep:
            // §7.1: a deeper breath every few seconds; no word, no sound, it does not wake.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(NativeChoices.FirstRun.asleepCue))
                if Task.isCancelled { return }
                if !reduceMotion { BotCue.play(.settled) }
            }
        case .waking:
            UIAccessibility.post(notification: .announcement, argument: String(localized: "firstRun.wake"))
            try? await Task.sleep(for: .seconds(NativeChoices.FirstRun.helloHold))
            if !Task.isCancelled, moment == .waking { moment = .show(0) }
        case .show(let beat):
            if voiceOver { return }   // 3.10: the show waits for "Geç"
            try? await Task.sleep(for: .seconds(NativeChoices.FirstRun.showBeat))
            if Task.isCancelled || moment != .show(beat) { return }
            if beat < 3 { moment = .show(beat + 1) } else { toName() }
        case .name: break
        }
    }

    private func saveName() {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !n.isEmpty {
            UserDefaults.standard.set(String(n.prefix(NativeChoices.FirstRun.nameLimit)), forKey: SettingsKey.botName)
            BotCue.play(.settled)
        }
        nameFocused = false
        model.advanceFirstRun(to: .world)
    }
}

/// Step 3: four wordless beats on the void. (a) a sentence in lyric type; (b) it becomes a thing's row beside the bot;
/// (c) the bot carries it up; (d) a grey sample home, the row lands among placeholder bars, the bot goes to rest.
/// Visibly a sample: nothing of it enters his data.
private struct FirstRunShow: View {
    let beat: Int
    let size: CGSize
    let reduceMotion: Bool
    @Environment(\.world) private var world

    var body: some View {
        let w = size.width, h = size.height, d = BotView.diameter
        let row = RowModel(id: "firstRun.show", area: .kendim, title: String(localized: "firstRun.show.thing"),
                           facts: String(localized: "firstRun.show.when"), form: .open)
        let rest = CGPoint(x: w - BotView.rightGap - d / 2, y: h - BotView.bottomGap - d / 2)
        let botAt: CGPoint = switch beat {
        case 0: CGPoint(x: w / 2, y: h * 0.62)
        case 1: CGPoint(x: Tokens.Space.gutter + d / 2, y: h * 0.5)
        case 2: CGPoint(x: Tokens.Space.gutter + d / 2, y: h * 0.26)
        default: rest
        }
        let rowAt: CGPoint = switch beat {
        case 1: CGPoint(x: w / 2 + d / 2, y: h * 0.5)
        case 2: CGPoint(x: w / 2 + d / 2, y: h * 0.26)
        default: CGPoint(x: w / 2, y: h * 0.42)
        }
        ZStack {
            if beat == 0 {
                Text(String(localized: "firstRun.show.said")).modifier(TextRoleModifier(role: Tokens.Text.stageLyricCurrent))
                    .foregroundStyle(world.palette.fg.color)
                    .multilineTextAlignment(.center)
                    .frame(width: w - Tokens.Space.gutter * 2)
                    .position(x: w / 2, y: h * 0.4)
                    .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1 : 0.6)))
            }
            if beat == 3 {
                // The sample home: grey placeholder bars, so it reads as a sample, not his home.
                VStack(spacing: 10) {
                    ForEach(0..<5, id: \.self) { i in
                        if i == 2 { Color.clear.frame(height: 44) }
                        else { Capsule().fill(world.palette.fg4.color.opacity(0.22)).frame(width: w * (i % 2 == 0 ? 0.78 : 0.62), height: 44) }
                    }
                }
                .position(x: w / 2, y: h * 0.42)
                .transition(.opacity)
            }
            if beat >= 1 {
                RowView(row: row)
                    .frame(width: beat == 3 ? w * 0.7 : w * 0.58)
                    .scaleEffect(beat == 3 ? 1 : 0.92)
                    .position(rowAt)
                    .transition(.opacity.combined(with: .scale(scale: reduceMotion ? 1 : 0.35)))
            }
            BotView(mood: beat == 3 ? .idle : .attend).position(botAt)
        }
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel(String(localized: "firstRun.show.label"))
        .accessibilityIdentifier("firstRun.show")
        .animation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.travel), value: beat)
    }
}

/// Step 6 on the veil: the microphone and speech recognition, and the two refusals (3.1, 3.2).
struct FirstRunVoice: View {
    @Environment(AppModel.self) private var model
    @Environment(\.world) private var world
    @Environment(\.scenePhase) private var scenePhase
    private enum Moment { case ask, micDenied, speechDenied }
    @State private var moment: Moment = .ask
    @State private var asking = false

    var body: some View {
        FirstRunVeil(line: line, note: note, noteLink: moment == .ask ? nil : String(localized: "speech.settingsTarget"),
                     choices: choices, identifier: id)
            .onAppear(perform: read)
            .onChange(of: scenePhase) { if scenePhase == .active, !asking { read() } }
    }

    private var id: String {
        switch moment { case .ask: "firstRun.mic.ask"; case .micDenied: "firstRun.mic.denied"; case .speechDenied: "firstRun.recognition.denied" }
    }
    private var line: String {
        switch moment {
        case .ask: String(localized: "firstRun.mic.ask")
        case .micDenied: String(localized: "firstRun.mic.denied")
        case .speechDenied: String(localized: "firstRun.recognition.denied")
        }
    }
    private var note: String {
        moment == .ask ? String(localized: "firstRun.mic.note") : String(localized: "firstRun.denied.note")
    }
    private var choices: [FirstRunChoice] {
        switch moment {
        case .ask:
            return [FirstRunChoice(title: String(localized: "firstRun.mic.notNow"), id: "firstRun.mic.notNow") { moment = .micDenied },
                    FirstRunChoice(title: String(localized: "firstRun.mic.yes"), lit: true, id: "firstRun.mic.yes") { ask() }]
        case .micDenied, .speechDenied:
            return [FirstRunChoice(title: String(localized: "firstRun.skipStep"), id: "firstRun.skipStep") { model.advanceFirstRun(to: .firstThing) },
                    FirstRunChoice(title: String(localized: "stage.again"), lit: true, id: "firstRun.again") { again() }]
        }
    }

    /// Already answered (after an erase, or granted elsewhere): skip silently, or open on the refusal (§7.5, 3.8).
    private func read() {
        switch (Permissions.mic, Permissions.speech) {
        case (.granted, .granted): model.advanceFirstRun(to: .firstThing)
        case (.denied, _): moment = .micDenied
        case (.granted, .denied): moment = .speechDenied
        case (.granted, .unknown) where moment != .ask: ask()
        default: break
        }
    }

    private func ask() {
        asking = true
        Task {
            defer { asking = false }
            guard await Permissions.askMic() else { moment = .micDenied; return }
            guard await Permissions.askSpeech() else { moment = .speechDenied; return }
            model.advanceFirstRun(to: .firstThing)
        }
    }

    /// "Bir daha dene": the system alert again while iOS still allows it, else the phone's settings.
    private func again() {
        let state = moment == .micDenied ? Permissions.mic : Permissions.speech
        if state == .unknown { ask() }
        else if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }
}

/// Step 8: the key, on the veil, when the first sentence is held for want of one (3.5 to 3.7).
struct FirstRunKey: View {
    @Environment(AppModel.self) private var model
    @Environment(\.world) private var world
    let words: String
    @State private var key = ""
    @State private var what = false
    @State private var under: String?
    @State private var later = false
    @FocusState private var focused: Bool

    var body: some View {
        GeometryReader { g in
            let d = BotView.diameter, S = Tokens.Surfaces.self
            ZStack(alignment: .top) {
                world.resolve(S.stageVeil.ground!, area: world.palette.fg).color.ignoresSafeArea()
                VStack(spacing: 0) {
                    Text(words).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                        .foregroundStyle(world.palette.fg3.color).lineLimit(2).multilineTextAlignment(.center)
                        .padding(.horizontal, Tokens.Space.gutter).padding(.top, 12)
                        .accessibilityIdentifier("firstRun.key.words")
                    BotView(mood: model.isChecking ? .think : .attend)
                        .padding(.top, max(0, g.size.height * NativeChoices.FirstRun.botUp - 60))
                    Text(later ? String(localized: "firstRun.key.laterLine") : String(localized: "firstRun.key.ask"))
                        .modifier(TextRoleModifier(role: Tokens.Text.stageSay))
                        .foregroundStyle(world.palette.fg.color).multilineTextAlignment(.center)
                        .padding(.horizontal, Tokens.Space.gutter).padding(.top, 18)
                        .accessibilityIdentifier(later ? "firstRun.key.laterLine" : "firstRun.key.ask")
                    if !later { field.padding(.top, 24) }
                    if let under {
                        Text(under).modifier(TextRoleModifier(role: Tokens.Text.rowMeta)).foregroundStyle(world.palette.fg2.color)
                            .padding(.top, 10).accessibilityIdentifier("firstRun.key.under")
                    }
                    if !later {
                        Text(String(localized: "firstRun.key.note")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                            .foregroundStyle(world.palette.fg3.color).padding(.top, 28)
                        Text(String(localized: "firstRun.key.what")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                            .foregroundStyle(world.palette.accent.color).padding(.top, 6)
                            .pressTap { what.toggle() }
                            .accessibilityIdentifier("firstRun.key.what")
                        if what {
                            Text(String(localized: "firstRun.key.whatLine")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                                .foregroundStyle(world.palette.fg3.color).multilineTextAlignment(.center)
                                .padding(.horizontal, Tokens.Space.gutter * 2).padding(.top, 6)
                            Text(String(localized: "firstRun.key.open")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                                .foregroundStyle(world.palette.accent.color).padding(.top, 6)
                                .pressTap { UIApplication.shared.open(NativeChoices.FirstRun.keyPage) }
                        }
                    }
                    Spacer(minLength: 0)
                    if !later {
                        FirstRunChoiceRow(choices: [FirstRunChoice(title: String(localized: "choice.later"), id: "firstRun.key.later") { takeLater() }])
                            .padding(.bottom, d / 2)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .onChange(of: model.keyCheck) { checked() }
    }

    private var field: some View {
        let S = Tokens.Surfaces.self
        return HStack(spacing: 10) {
            SecureField(String(localized: "firstRun.key.placeholder"), text: $key)
                .modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                .foregroundStyle(world.palette.fg.color)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .submitLabel(.return)
                .focused($focused)
                .onSubmit { save(key) }
                .padding(.horizontal, 14).frame(height: S.ctl.size[1].pt)
                .background(Plate(surface: S.ctl))
                .accessibilityIdentifier("firstRun.key.field")
            PasteButton(payloadType: String.self) { strings in
                if let s = strings.first { Task { @MainActor in key = s; save(s) } }
            }
            .labelStyle(.titleOnly)
            .buttonBorderShape(.capsule)
            .tint(world.palette.accent.color)
            .accessibilityIdentifier("firstRun.key.paste")
        }
        .padding(.horizontal, Tokens.Space.gutter)
    }

    private func save(_ k: String) {
        guard !k.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !model.isChecking else { return }
        under = nil
        focused = false
        model.saveKeyForFirstRun(k)
    }

    private func checked() {
        guard let c = model.keyCheck else { return }
        switch c {
        case .valid:
            key = ""
            model.send(.retryHeld)   // the held words are placed (step 9)
        case .failed(.offline):
            under = String(localized: "check.offline")   // 3.7: the key stays; the words are held, the run is done
            Task {
                try? await Task.sleep(for: .seconds(NativeChoices.FirstRun.lineHold))
                model.send(.retryHeld)
                model.advanceFirstRun(to: .done)
            }
        case .failed(.keyRejected), .failed(.noKey):
            under = String(localized: "check.rejected")   // 3.6: never red; the bad key is not left behind
            key = ""
            model.removeKey()
        case .failed:
            under = String(localized: "check.other")
            key = ""
        }
    }

    /// 3.5: "Sonra": the promise, then the stage closes by itself; the words stay held.
    private func takeLater() {
        later = true
        focused = false
        Task {
            try? await Task.sleep(for: .seconds(NativeChoices.FirstRun.laterHold))
            model.botLineOverride = (String(localized: "firstRun.key.laterLine"), false)
            model.advanceFirstRun(to: .done)
            model.send(.dismiss)
        }
    }
}

// MARK: Parts

struct FirstRunChoice: Identifiable {
    let title: String
    var lit = false
    let id: String
    let action: () -> Void
}

/// The veil (stage ground over the blurred home): the bot up, one line, lower and apart a small second line, the
/// choices on one rule at the bottom.
struct FirstRunVeil: View {
    @Environment(\.world) private var world
    let line: String
    let note: String
    var noteLink: String?
    let choices: [FirstRunChoice]
    let identifier: String

    var body: some View {
        GeometryReader { g in
            let d = BotView.diameter
            ZStack(alignment: .top) {
                world.resolve(Tokens.Surfaces.stageVeil.ground!, area: world.palette.fg).color.ignoresSafeArea()
                VStack(spacing: 0) {
                    BotView(mood: .attend).padding(.top, g.size.height * NativeChoices.FirstRun.botUp)
                    Text(line).modifier(TextRoleModifier(role: Tokens.Text.stageSay))
                        .foregroundStyle(world.palette.fg.color).multilineTextAlignment(.center)
                        .padding(.horizontal, Tokens.Space.gutter).padding(.top, 18)
                        .accessibilityIdentifier(identifier)
                    // The helper line at the bot line's size and tone (lead, as walk W5): readable, still apart.
                    Text(noted).modifier(TextRoleModifier(role: Tokens.Text.stageSay))
                        .foregroundStyle(world.palette.fg.color).multilineTextAlignment(.center)
                        .tint(world.palette.accent.color)
                        .padding(.horizontal, Tokens.Space.gutter).padding(.top, 48)
                        .accessibilityIdentifier("firstRun.note")
                    Spacer(minLength: 0)
                    FirstRunChoiceRow(choices: choices).padding(.bottom, d / 2)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    /// The note with its link words opening the phone's settings (as the stage's speech note does).
    private var noted: AttributedString {
        var a = AttributedString(note)
        if let noteLink, let r = a.range(of: noteLink) { a[r].link = URL(string: UIApplication.openSettingsURLString); a[r].foregroundColor = world.palette.accent.color }
        return a
    }
}

struct FirstRunChoiceRow: View {
    @Environment(\.world) private var world
    let choices: [FirstRunChoice]
    var body: some View {
        let S = Tokens.Surfaces.self
        HStack(spacing: 12) {
            ForEach(choices) { c in
                Text(c.title).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                    .foregroundStyle(world.resolve((c.lit ? S.ctlKeyOn : S.ctl).text!, area: world.palette.fg).color)
                    .padding(.horizontal, Tokens.Space.gutter)
                    .frame(height: S.ctl.size[1].pt)
                    .background(Plate(surface: c.lit ? S.ctlKeyOn : S.ctl))
                    .contentShape(Capsule())
                    .pressTap(c.action)
                    .accessibilityLabel(c.title)
                    .accessibilityIdentifier(c.id)
            }
        }
    }
}
