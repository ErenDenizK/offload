import SwiftUI
import OffloadKit
import OffloadCore

/// Settings (§60, §65, D81 #1–3, T87 #1; structure and copy from sketches/settings/skeleton.html): the stage becomes
/// settings, full height, over the blurred home and its light. Built only from the app's own parts (no stock list,
/// form or controls): the open group's box and its pieces as rows, the home's type, clay controls (ctl / ctlKeyOn),
/// our own back. A short list, each row saying its state and opening a full page.
/// Feeling: the same quiet room, its drawer opened.
struct SettingsView: View {
    var onClose: () -> Void = {}
    var onPicker: () -> Void = {}
    /// The page to open on (the stage's key failures open the key page).
    var start: SetPage? = nil
    @Environment(AppModel.self) var model
    @Environment(\.world) private var world
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stack: [SetPage] = []
    #if DEBUG
    @State var showGallery = false
    @State var diagnostics: [(String, String)] = []
    @State var devLog = DevLog.enabled
    #endif

    var body: some View {
        let page = stack.last
        ZStack(alignment: .top) {
            world.resolve(Tokens.Surfaces.stageVeil.ground!, area: world.palette.fg).color.ignoresSafeArea()
            VStack(spacing: 0) {
                bar(back: page != nil)
                ZStack {
                    content(page)
                        .id(page)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .move(edge: .trailing).combined(with: .opacity)))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .clipped()
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.settle), value: stack)
        .onAppear { if let start, stack.isEmpty { stack = [start] } }
        #if DEBUG
        .onAppear {   // -open settings.<bot|key|knows|notify|sound|data>
            let pages: [String: SetPage] = ["bot": .bot, "key": .key, "knows": .knows, "notify": .notify, "sound": .sound, "data": .data, "about": .about, "developer": .developer]
            if let o = UserDefaults.standard.string(forKey: "open"), o.hasPrefix("settings."), let p = pages[String(o.dropFirst(9))] { stack = [p] }
        }
        #endif
    }

    private func push(_ p: SetPage) { stack.append(p) }

    /// Our bar: "Geri" on a page (left), "Bitti" always (right), on the stage controls' clay.
    private func bar(back: Bool) -> some View {
        HStack {
            if back {
                SetButton(title: String(localized: "settings.back"), lit: false) { _ = stack.popLast() }
                    .accessibilityIdentifier("settings.back")
            }
            Spacer()
            SetButton(title: String(localized: "settings.done"), lit: true, action: onClose)
                .accessibilityIdentifier("settings.done")
        }
        .padding(.horizontal, Tokens.Space.gutter)
        .padding(.top, NativeChoices.Settings.barTop)
    }

    @ViewBuilder private func content(_ page: SetPage?) -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: NativeChoices.Settings.blockGap) {
                SetTitle(text: page?.title ?? String(localized: "settings.title"))
                switch page {
                case nil: root
                case .bot: BotPage(push: push)
                case .key: KeyPage()
                case .knows: KnowsPage()
                case .notify: NotifyPage()
                case .sound: SoundPage()
                case .data: DataPage(onErased: onClose)
                case .about: AboutPage()
                #if DEBUG
                case .developer: developerPage
                #else
                case .developer: EmptyView()
                #endif
                }
            }
            .padding(.horizontal, Tokens.Space.gutter)
            .padding(.bottom, Tokens.Space.gutter * 2)
        }
    }

    @AppStorage(SettingsKey.speechLanguage) private var speechLanguage = SettingsKey.turkish

    private var root: some View {
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetGroup {
                SetRow(title: String(localized: "settings.ortam"), value: "\(model.worldID.name) · \(World.stopName(model.worldID, model.fullness))", action: onPicker)
                    .accessibilityIdentifier("settings.ortam")
                SetRow(title: String(localized: "settings.bot"), value: model.hasKey ? String(localized: "settings.key.on") : String(localized: "settings.key.off")) { push(.bot) }
                SetRow(title: String(localized: "settings.sound"), value: speechLanguage == SettingsKey.english ? "English" : "Türkçe") { push(.sound) }
                SetRow(title: String(localized: "settings.data"), value: String(localized: "settings.data.here")) { push(.data) }
                SetRow(title: String(localized: "settings.notify"),
                       value: model.reminderSettings.enabled && model.notifyStatus != .denied ? String(localized: "settings.notify.on") : String(localized: "settings.notify.off")) { push(.notify) }
                    .accessibilityIdentifier("settings.notify")
                // Bildiklerim (§90): shown while the build's memory flag is on (a developer switch for now).
                if model.memoryOn {
                    SetRow(title: String(localized: "settings.knows"), value: model.session.knows.on ? "" : String(localized: "settings.notify.off")) { push(.knows) }
                        .accessibilityIdentifier("settings.knows")
                }
                SetRow(title: String(localized: "settings.about"), value: AboutPage.shortVersion) { push(.about) }
                    .accessibilityIdentifier("settings.about")
                #if DEBUG
                SetRow(title: String(localized: "settings.developer"), value: model.engine == .typed ? "typed" : "speech") { push(.developer) }
                #endif
            }
            SetNote(text: String(localized: "settings.longpress"))
        }
    }
}

enum SetPage: Hashable {
    case bot, key, knows, notify, sound, data, about, developer
    var title: String {
        switch self {
        case .bot: return String(localized: "settings.bot")
        case .key: return String(localized: "settings.key.section")
        case .knows: return String(localized: "settings.knows")
        case .notify: return String(localized: "settings.notify")
        case .sound: return String(localized: "settings.sound")
        case .data: return String(localized: "settings.data")
        case .about: return String(localized: "settings.about")
        case .developer: return String(localized: "settings.developer")
        }
    }
}

/// Stored settings (UserDefaults). The speech language is read by the speech engine; sounds and haptics by Feedback.
enum SettingsKey {
    static let botName = "settings.botName"
    static let botTalk = "settings.botTalk"
    static let speechLanguage = "settings.speechLanguage"
    static let sounds = "settings.sounds"
    static let haptics = "settings.haptics"
    static let turkish = "tr-TR", english = "en-US"
    /// On unless turned off.
    static func on(_ key: String) -> Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
}

// MARK: Pages

/// Bot: a name (optional; told to the agent once per conversation, §86), how much it talks (stored; the assistant does not read it yet), and
/// the Claude key outside the developer section (the onboarding's "Sonra" branch needs a way in).
private struct BotPage: View {
    var push: (SetPage) -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.world) private var world
    @AppStorage(SettingsKey.botName) private var botName = ""
    @AppStorage(SettingsKey.botTalk) private var botTalk = 1
    /// §86: the name and the talk level reach the agent (AgentConfig.botName, .saysLess).
    static let nameReachesAgent = true
    static let talkReachesAgent = true
    var body: some View {
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetGroup {
                if Self.nameReachesAgent { SetLine(title: String(localized: "settings.bot.name")) {
                    TextField("", text: $botName, prompt: Text(String(localized: "settings.bot.unnamed")).foregroundStyle(world.palette.fg3.color))
                        .multilineTextAlignment(.trailing)
                        .modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                        .foregroundStyle(world.palette.fg2.color)
                        .submitLabel(.done)
                        .accessibilityIdentifier("settings.bot.name.field")
                        .onChange(of: botName) { if botName.count > 16 { botName = String(botName.prefix(16)) } }
                } }
                if Self.talkReachesAgent { SetLine(title: String(localized: "settings.bot.talk")) {
                    ClaySegment(options: [String(localized: "settings.bot.talk.less"), String(localized: "settings.bot.talk.usual")], selection: $botTalk)
                } }
                SetRow(title: String(localized: "settings.key.section"),
                       value: model.hasKey ? String(localized: "settings.key.on") : String(localized: "settings.key.off")) { push(.key) }
            }
            if Self.nameReachesAgent { SetNote(text: String(localized: "settings.bot.note")) }
        }
    }
}

/// The Claude key (Keychain only): save, test, remove.
private struct KeyPage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.world) private var world
    @State private var keyText = ""
    var body: some View {
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetGroup {
                SetLine(title: String(localized: "settings.key.label")) {
                    SecureField("", text: $keyText, prompt: Text(verbatim: "sk-ant-…").foregroundStyle(world.palette.fg3.color))
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit(save)
                        .accessibilityIdentifier("settings.key.field")
                        .multilineTextAlignment(.trailing)
                        .modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                        .foregroundStyle(world.palette.fg2.color)
                }
                SetRow(title: String(localized: "settings.key.save"), value: "", chevron: false, action: save)
                if model.hasKey {
                    SetRow(title: String(localized: "settings.key.test"), value: model.isChecking ? "…" : (model.keyCheck.map { Words.check($0) } ?? ""), chevron: false) {
                        model.checkKey()
                    }
                    SetRow(title: String(localized: "settings.key.remove"), value: "", chevron: false) { model.removeKey() }
                }
            }
            SetNote(text: model.hasKey ? String(localized: "settings.key.saved") : String(localized: "settings.key.missing"))
        }
    }

    private func save() {
        guard !keyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        model.saveKey(keyText); keyText = ""
    }
}

/// Bildiklerim (§90, ios/handoff_memory_app_side.md §4): what the bot keeps about him, grouped by kind; one field to
/// add, a long press to forget one, "Hepsini unut" after one question; his switch "Aklımda tutayım". No dates, no
/// counts, no "learned from". Feeling: trust, "I can see everything it knows".
private struct KnowsPage: View {
    @Environment(AppModel.self) private var model
    @Environment(\.world) private var world
    @State private var newText = ""
    @State private var refusal: String?
    @State private var askAll = false
    var body: some View {
        let k = model.session.knows
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetNote(text: String(localized: "settings.knows.note"))
            SetGroup {
                SetLine(title: String(localized: "settings.knows.switch")) {
                    ClaySwitch(isOn: Binding(get: { k.on }, set: { model.send(.knows(.turn(on: $0))) }))
                        .accessibilityIdentifier("settings.knows.switch")
                }
            }
            if !k.on { SetNote(text: String(localized: "settings.knows.off")) }
            if k.facts.isEmpty {
                SetGroup { SetLine(title: String(localized: "settings.knows.empty"), quiet: true) { EmptyView() } }
            }
            ForEach(Knows.Fact.Kind.allCases, id: \.self) { kind in
                let facts = k.facts.filter { $0.kind == kind }
                if !facts.isEmpty {
                    VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
                        SetNote(text: Self.groupName(kind))
                        SetGroup {
                            ForEach(facts) { f in
                                FactRow(text: f.text) { model.send(.knows(.forget([f.id]))) }
                                    .accessibilityIdentifier("settings.knows.fact." + f.id)
                            }
                        }
                    }
                }
            }
            if k.on {
                SetGroup {
                    SetLine(title: String(localized: "settings.knows.add")) {
                        TextField("", text: $newText, prompt: Text(String(localized: "settings.knows.add.hint")).foregroundStyle(world.palette.fg3.color))
                            .multilineTextAlignment(.trailing)
                            .modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                            .foregroundStyle(world.palette.fg2.color)
                            .submitLabel(.done)
                            .onSubmit(add)
                            .onChange(of: newText) { refusal = nil; if newText.count > Knows.maxFactCharacters { newText = String(newText.prefix(Knows.maxFactCharacters)) } }
                            .accessibilityIdentifier("settings.knows.add.field")
                    }
                }
                if let refusal { SetNote(text: refusal) }
            }
            if !k.facts.isEmpty {
                SetGroup {
                    SetRow(title: String(localized: "settings.knows.forgetAll"),
                           value: askAll ? String(localized: "settings.data.erase.cancel") : "", chevron: false) { askAll.toggle() }
                        .accessibilityIdentifier("settings.knows.forgetAll")
                    if askAll {
                        SetNote(text: String(localized: "settings.knows.forgetAll.ask")).padding(.vertical, Tokens.Surfaces.groupInner.gap)
                        SetRow(title: String(localized: "settings.knows.forget"), value: "", chevron: false) {
                            model.send(.knows(.forgetAll)); askAll = false
                        }
                        .accessibilityIdentifier("settings.knows.forgetAll.yes")
                    }
                }
            }
        }
    }

    private func add() {
        let text = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        switch model.session.knows.keeping(.other, text, on: model.now.day) {
        case .success:
            model.send(.knows(.add(text, kind: .other))); newText = ""; refusal = nil
        case .failure(let r):
            switch r {
            case .full: refusal = String(localized: "settings.knows.full")
            case .similar: refusal = String(localized: "settings.knows.similar")
            case .notKept: refusal = String(localized: "settings.knows.notKept")
            case .off, .empty, .tooLong, .unknown: refusal = nil
            }
        }
    }

    static func groupName(_ k: Knows.Fact.Kind) -> String {
        switch k {
        case .person: return String(localized: "settings.knows.person")
        case .work: return String(localized: "settings.knows.work")
        case .routine: return String(localized: "settings.knows.routine")
        case .other: return String(localized: "settings.knows.other")
        }
    }
}

/// One fact: its text, whole (it may take two or three lines); a long press offers "Unut".
private struct FactRow: View {
    let text: String
    var forget: () -> Void
    @Environment(\.world) private var world
    var body: some View {
        SetPiece {
            Text(verbatim: text).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                .foregroundStyle(world.resolve(Tokens.Surfaces.piece.text!, area: world.palette.fg).color)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
        }
        .contextMenu { Button(String(localized: "settings.knows.forget"), role: .destructive, action: forget) }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: Text(String(localized: "settings.knows.forget")), forget)
    }
}

/// Bildirimler (§74 point 6): one switch, how long before, what it sends (two examples built from the real lines,
/// following the lead chosen). With iOS's permission off: the way to the phone's settings.
private struct NotifyPage: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        let s = model.reminderSettings, blocked = model.notifyStatus == .denied
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetGroup {
                SetLine(title: String(localized: "settings.notify.switch")) {
                    ClaySwitch(isOn: Binding(get: { s.enabled && !blocked }, set: { model.turnRemindersOn($0) }))
                        .accessibilityIdentifier("settings.notify.switch")
                }
                // §91: off by default; dimmed and inactive while reminders are off (the stored value stays).
                SetLine(title: String(localized: "settings.notify.ask")) {
                    ClaySwitch(isOn: Binding(get: { model.session.asking }, set: { model.setAsking($0) }))
                        .accessibilityIdentifier("settings.notify.ask")
                        .disabled(!(s.enabled && !blocked))
                }
                .opacity(s.enabled && !blocked ? 1 : NativeChoices.Settings.dimmed)
                SetLine(title: String(localized: "settings.notify.lead")) {
                    ClaySegment(options: [String(localized: "settings.notify.lead15"), String(localized: "settings.notify.lead30"),
                                          String(localized: "settings.notify.lead60")],
                                selection: Binding(get: { ReminderSettings.leads.firstIndex(of: s.leadMinutes) ?? 1 },
                                                   set: { model.setReminders(ReminderSettings(enabled: s.enabled, leadMinutes: ReminderSettings.leads[$0])) }))
                }
            }
            if blocked {
                SetNote(text: String(localized: "settings.notify.blocked"))
                SetButton(title: String(localized: "settings.notify.openSettings"), lit: false) {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                }
                .accessibilityIdentifier("settings.notify.openSettings")
            } else {
                SetNote(text: String(localized: "settings.notify.note"))
            }
            VStack(spacing: Tokens.Surfaces.groupInner.gap) {
                let entry = ClockTime(hour: 19, minute: 0)!, lead = s.leadMinutes
                let fire = ClockTime(hour: (entry.minutes - lead) / 60, minute: (entry.minutes - lead) % 60)!
                SetExample(time: fire.hhmm,
                           line: Words.reminder(.before(time: entry, title: String(localized: "settings.notify.exTitle1"), minutes: lead)),
                           choices: [])
                SetExample(time: "10:59", line: Words.reminder(.now(title: String(localized: "settings.notify.exTitle2"))),
                           choices: [String(localized: "reminder.close"), String(localized: "reminder.later")])
            }
            .opacity(s.enabled && !blocked ? 1 : NativeChoices.Settings.dimmed)
            // §91: what an ask looks like, through the same line; the slot from the kit.
            SetNote(text: String(localized: "settings.notify.ask.note"))
            SetExample(time: (AskPlan.slot() ?? ClockTime(hour: 20, minute: 30)!).hhmm,
                       line: Words.ask(.stillHere(title: String(localized: "settings.notify.exTitle2"), time: ClockTime(hour: 11, minute: 0)!)),
                       choices: PlannedAsk.Kind.passed.actions.map(Words.askAction))
                .opacity(s.enabled && !blocked && model.session.asking ? 1 : NativeChoices.Settings.dimmed)
        }
    }
}

/// The language he speaks (the speech engine's locale), sounds and haptics (Feedback).
private struct SoundPage: View {
    @AppStorage(SettingsKey.speechLanguage) private var speechLanguage = SettingsKey.turkish
    @AppStorage(SettingsKey.sounds) private var sounds = true
    @AppStorage(SettingsKey.haptics) private var haptics = true
    var body: some View {
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetGroup {
                SetLine(title: String(localized: "settings.sound.language")) {
                    ClaySegment(options: ["Türkçe", "English"],
                                selection: Binding(get: { speechLanguage == SettingsKey.english ? 1 : 0 },
                                                   set: { speechLanguage = $0 == 1 ? SettingsKey.english : SettingsKey.turkish }))
                }
            }
            SetNote(text: String(localized: "settings.sound.appLanguage"))   // 5.4: which language the app and the bot use
                .accessibilityIdentifier("settings.sound.appLanguage")
            SetNote(text: String(localized: "settings.sound.note"))
            SetGroup {
                SetLine(title: String(localized: "settings.sound.sounds")) { ClaySwitch(isOn: $sounds) }
                SetLine(title: String(localized: "settings.sound.haptics")) { ClaySwitch(isOn: $haptics) }
            }
        }
    }
}

/// His data: everything stays on this phone. Export to a file (the share sheet); erase everything with the sentence
/// and a hold.
private struct DataPage: View {
    var onErased: () -> Void
    @Environment(AppModel.self) private var model
    @State private var erasing = false
    var body: some View {
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetNote(text: String(localized: "settings.data.note"))
            let held = model.session.queue.waiting.count
            if held > 0 {
                SetNote(text: String(localized: "settings.data.held \(held)")).accessibilityIdentifier("settings.data.held")
            }
            SetGroup {
                ShareLink(item: ExportCopy(model: model), preview: SharePreview(String(localized: "settings.data.file"), image: Image("ShareMark"))) {
                    SetRowFace(title: String(localized: "settings.data.export"), value: String(localized: "settings.data.export.action"), chevron: false)
                }
                .buttonStyle(PressButtonStyle())   // 4.1: the common press
                #if DEBUG
                .accessibilityValue(AppModel.exportCopies.isEmpty ? "no copy" : "copy")   // UI tests: nothing written by looking
                #endif
                SetRow(title: String(localized: "settings.data.erase"),
                       value: erasing ? String(localized: "settings.data.erase.cancel") : String(localized: "settings.data.erase.action"), chevron: false) {
                    erasing.toggle()
                }
                if erasing {
                    SetNote(text: (model.memoryOn ? String(localized: "settings.data.erase.sentence.knows") : String(localized: "settings.data.erase.sentence"))).padding(.vertical, Tokens.Surfaces.groupInner.gap)
                    HoldToErase { model.eraseAll(); onErased() }
                }
            }
        }
    }
}

/// The export copy for the share sheet: written when he shares it, not when the page is drawn.
private struct ExportCopy: Transferable {
    let model: AppModel
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { copy in
            SentTransferredFile(try await MainActor.run { try copy.model.writeExport() })
        }
    }
}

/// Hakkında: the version, what leaves the phone, where the data is, how to delete it (docs/handoff batch 1, 1.3).
private struct AboutPage: View {
    /// The feedback address; empty until there is one, and then the block shows.
    static let feedbackAddress = ""
    static var shortVersion: String { (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0" }
    @Environment(\.world) private var world
    @Environment(AppModel.self) private var model
    var body: some View {
        let i = Bundle.main.infoDictionary ?? [:]
        let build = (i["CFBundleVersion"] as? String) ?? "1"
        let commit = (i["OffloadCommit"] as? String) ?? "", built = (i["OffloadBuilt"] as? String) ?? ""
        VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetGroup {
                SetLine(title: String(localized: "settings.about.version")) { value("\(Self.shortVersion) (\(build))") }
                if !commit.isEmpty { SetLine(title: String(localized: "settings.about.build")) { value("\(commit) · \(built)") } }
            }
            heading(String(localized: "settings.about.leaves.title"))
            SetNote(text: String(localized: "settings.about.voice"))
            SetNote(text: String(localized: "settings.about.words"))
            if model.memoryOn { SetNote(text: String(localized: "settings.about.words.knows")) }   // §90 privacy text
            SetNote(text: String(localized: "settings.about.terms"))
            SetNote(text: String(localized: "settings.about.keyCheck"))
            SetNote(text: String(localized: "settings.about.nothingElse"))
            heading(String(localized: "settings.about.where.title"))
            SetNote(text: String(localized: "settings.about.where"))
            if model.memoryOn { SetNote(text: String(localized: "settings.about.where.knows")) }
            SetNote(text: String(localized: "settings.about.key"))
            heading(String(localized: "settings.about.delete.title"))
            SetNote(text: String(localized: "settings.about.delete"))
            if model.memoryOn { SetNote(text: String(localized: "settings.about.delete.knows")) }
            #if DEBUG
            if DevLog.enabled { SetNote(text: String(localized: "settings.about.devlog")) }
            #endif
            if !Self.feedbackAddress.isEmpty {
                heading(String(localized: "settings.about.feedback.title"))
                SetNote(text: String(localized: "settings.about.feedback \(Self.feedbackAddress)"))
            }
        }
    }

    private func value(_ s: String) -> some View {
        Text(verbatim: s).modifier(TextRoleModifier(role: Tokens.Text.pieceFull)).foregroundStyle(world.palette.fg2.color).lineLimit(1)
    }

    /// A topic's short heading in the row title type, inset like the notes.
    private func heading(_ text: String) -> some View {
        Text(verbatim: text).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
            .foregroundStyle(world.resolve(Tokens.Surfaces.piece.text!, area: world.palette.fg).color)
            .padding(.horizontal, Tokens.Surfaces.groupInner.padding[3] + Tokens.Surfaces.heardRow.padding[1])
            .padding(.top, NativeChoices.Settings.noteGap)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: Parts (the app's own: the open group's box, its pieces, the home's type, clay controls)

/// A page's title: the home's sentence type.
private struct SetTitle: View {
    let text: String
    @Environment(\.world) private var world
    var body: some View {
        Text(text).modifier(TextRoleModifier(role: Tokens.Text.headerSentence))
            .foregroundStyle(world.resolve(Tokens.Surfaces.headerSentence.text!, area: world.palette.fg).color)
            .padding(.top, NativeChoices.Settings.titleTop)
            .accessibilityAddTraits(.isHeader)
    }
}

/// The open group's box: its pieces inside with the group's own inset and gap.
private struct SetGroup<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        let S = Tokens.Surfaces.self
        VStack(spacing: S.groupInner.gap) { content() }
            .padding(EdgeInsets(top: S.groupInner.padding[2], leading: S.groupInner.padding[3], bottom: S.groupInner.padding[2], trailing: S.groupInner.padding[1]))
            .background(Plate(surface: S.groupOpen))
    }
}

/// A row that opens or does something: a piece with its title, its state on the right and a small arrow.
private struct SetRow: View {
    let title: String
    var value: String
    var chevron = true
    var action: () -> Void
    var body: some View {
        SetRowFace(title: title, value: value, chevron: chevron)
            .pressTap(action)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
    }
}

struct SetRowFace: View {
    let title: String
    var value: String
    var chevron = true
    @Environment(\.world) private var world
    var body: some View {
        SetPiece {
            HStack(spacing: Tokens.Surfaces.heardRow.gap) {
                Text(title).modifier(TextRoleModifier(role: Tokens.Text.pieceFull)).lineLimit(2)   // larger text: a long title wraps
                    .foregroundStyle(world.resolve(Tokens.Surfaces.piece.text!, area: world.palette.fg).color)
                Spacer(minLength: 0)
                Text(value).modifier(TextRoleModifier(role: Tokens.Text.rowMeta)).lineLimit(1)
                    .foregroundStyle(world.palette.fg2.color)
                if chevron {
                    Image(systemName: "chevron.forward").font(Tokens.Text.rowMeta.font).foregroundStyle(world.palette.fg3.color)
                }
            }
        }
    }
}

/// A row with a control of its own on the right (a field, a switch, a choice).
private struct SetLine<Trailing: View>: View {
    let title: String
    var quiet = false
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.world) private var world
    var body: some View {
        SetPiece {
            HStack(spacing: Tokens.Surfaces.heardRow.gap) {
                Text(title).modifier(TextRoleModifier(role: Tokens.Text.pieceFull)).lineLimit(2)   // larger text: a long title wraps
                    .foregroundStyle(quiet ? world.palette.fg2.color : world.resolve(Tokens.Surfaces.piece.text!, area: world.palette.fg).color)
                Spacer(minLength: 0)
                trailing()
            }
        }
    }
}

/// One piece: the open group's piece plate, one height for every row (Surfaces.piece), the one-line row's inset.
private struct SetPiece<Content: View>: View {
    @ViewBuilder var content: () -> Content
    static var textInset: CGFloat { 8 }
    var body: some View {
        let S = Tokens.Surfaces.self
        content()
            .padding(.horizontal, S.heardRow.padding[1])
            .padding(.vertical, Self.textInset)   // larger text grows the piece; at the standard size the height holds
            .frame(maxWidth: .infinity, minHeight: S.piece.size[1].pt)
            .background(Plate(surface: S.piece))
            .contentShape(RoundedRectangle(cornerRadius: S.piece.corners?.topLeft ?? 12, style: .continuous))   // the whole piece takes the touch, not only its words
    }
}

/// A note under or above a group: the row's meta type, inset to the pieces' text.
#if DEBUG
/// Geliştirici: the thinking props (round 6), on by default in debug builds.
private struct ThinkingPropsRow: View {
    @AppStorage(ThinkingWait.enabledKey) private var on = true
    var body: some View { ClaySwitch(isOn: $on).accessibilityIdentifier("developer.thinkingProps") }
}

/// Geliştirici (§99): one of the three closed eyes (Hoşnut, Kapak, Kil izi).
private struct EyeCloseRow: View {
    let key: String
    let fallback: EyeClose
    @AppStorage private var raw: String
    init(key: String, fallback: EyeClose) {
        self.key = key; self.fallback = fallback
        _raw = AppStorage(wrappedValue: fallback.rawValue, key)
    }
    var body: some View {
        let all = EyeClose.allCases
        ClaySegment(options: ["Hoşnut", "Kapak", "Kil izi"],
                    selection: Binding(get: { all.firstIndex(of: EyeClose(rawValue: raw) ?? fallback) ?? 0 }, set: { raw = all[$0].rawValue }))
            .accessibilityIdentifier("developer." + key)
    }
}
#endif

private struct SetNote: View {
    let text: String
    @Environment(\.world) private var world
    var body: some View {
        Text(text).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
            .foregroundStyle(world.palette.fg2.color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Tokens.Surfaces.groupInner.padding[3] + Tokens.Surfaces.heardRow.padding[1])
    }
}

/// How it would ask (Bildirimler): a time, one line, two choices; shown, not live.
private struct SetExample: View {
    let time: String
    let line: String
    let choices: [String]
    @Environment(\.world) private var world
    var body: some View {
        let S = Tokens.Surfaces.self
        VStack(alignment: .leading, spacing: S.groupInner.gap * 2) {
            Text(verbatim: time).modifier(TextRoleModifier(role: Tokens.Text.rowMeta)).foregroundStyle(world.palette.fg3.color)
            Text(line).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                .foregroundStyle(world.resolve(S.piece.text!, area: world.palette.fg).color)
                .fixedSize(horizontal: false, vertical: true)
            if !choices.isEmpty { HStack(spacing: S.groupInner.gap * 2) {
                ForEach(choices, id: \.self) { c in
                    Text(c).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                        .foregroundStyle(world.resolve(S.ctl.text!, area: world.palette.fg).color)
                        .padding(.horizontal, S.heardRow.padding[1]).frame(height: NativeChoices.Settings.chip)
                        .background(Plate(surface: S.ctl))
                }
            } }
        }
        .padding(S.heardRow.padding[1])
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Plate(surface: S.groupOpen))
        .accessibilityElement(children: .combine)
    }
}

/// Our button: a clay pill (the stage's controls), cream when it is the main one.
private struct SetButton: View {
    let title: String
    var lit: Bool
    var action: () -> Void
    @Environment(\.world) private var world
    var body: some View {
        let S = Tokens.Surfaces.self
        Text(title).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
            .foregroundStyle(world.resolve((lit ? S.ctlKeyOn : S.ctl).text!, area: world.palette.fg).color)
            .padding(.horizontal, Tokens.Space.gutter)
            .frame(height: S.ctl.size[1].pt)
            .background(Plate(surface: lit ? S.ctlKeyOn : S.ctl))
            .contentShape(Capsule())
            .pressTap(action)
            .accessibilityAddTraits(.isButton)
    }
}

/// Our switch: a clay groove and a clay knob, flat in the plane (§58); cream when on.
struct ClaySwitch: View {
    @Binding var isOn: Bool
    var body: some View {
        let S = Tokens.Surfaces.self, W = NativeChoices.Settings.switchSize, k = W.height - NativeChoices.Settings.switchInset * 2
        ZStack(alignment: isOn ? .trailing : .leading) {
            ZStack { Plate(surface: S.ctl); Plate(surface: S.ctlKeyOn).opacity(isOn ? 0.55 : 0) }
            Plate(surface: S.ctlKeyOn).frame(width: k, height: k).padding(NativeChoices.Settings.switchInset)
        }
        .frame(width: W.width, height: W.height)
        .contentShape(Capsule())
        .animation(Anim.spring(Tokens.Motion.quick), value: isOn)
        .pressTap { isOn.toggle() }
        .accessibilityElement()
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(Text(isOn ? String(localized: "settings.on") : String(localized: "settings.off")))
    }
}

/// Our choice between a few words: clay pills, the chosen one cream.
struct ClaySegment: View {
    let options: [String]
    @Binding var selection: Int
    @Environment(\.world) private var world
    var body: some View {
        let S = Tokens.Surfaces.self
        HStack(spacing: S.groupInner.gap) {
            ForEach(options.indices, id: \.self) { i in
                let on = i == selection
                Text(options[i]).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                    .foregroundStyle(world.resolve((on ? S.ctlKeyOn : S.ctl).text!, area: world.palette.fg).color)
                    .padding(.horizontal, S.heardRow.padding[1] * 3 / 4).frame(height: NativeChoices.Settings.chip)
                    .background(Plate(surface: on ? S.ctlKeyOn : S.ctl))
                    .contentShape(Capsule())
                    .animation(Anim.spring(Tokens.Motion.quick), value: on)
                    .pressTap { selection = i }
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
    }
}

/// "Silmek için basılı tut": a piece that fills with cream while held; at full, it erases.
private struct HoldToErase: View {
    var onDone: () -> Void
    @State private var held = false
    @Environment(\.world) private var world
    var body: some View {
        let S = Tokens.Surfaces.self, d = NativeChoices.Settings.holdToErase
        SetPiece {
            Text(String(localized: "settings.data.erase.hold")).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                .foregroundStyle(world.resolve(S.piece.text!, area: world.palette.fg).color)
                .frame(maxWidth: .infinity)
        }
        .background(alignment: .leading) {
            GeometryReader { g in
                Plate(surface: S.ctlKeyOn).opacity(0.35)
                    .frame(width: held ? g.size.width : 0)
                    .animation(held ? .linear(duration: d) : Anim.spring(Tokens.Motion.quick), value: held)
            }
            .clipShape(RoundedRectangle(cornerRadius: S.piece.corners?.topLeft ?? 12, style: .continuous))
        }
        .onLongPressGesture(minimumDuration: d, pressing: { down in
            if down && !held { Feedback.shared.play(.selection) }   // 4.1: the touch-down haptic
            held = down
        }, perform: onDone)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#if DEBUG
extension SettingsView {
    /// Geliştirici (developer builds only), in the same parts as the other pages (T91 #2): the speech engine, what
    /// calls cost, the light's voice strength, the empty home's layout, the sample days, the Gallery, the developer
    /// log and its diagnostics (plain text inside).
    var developerPage: some View {
        @Bindable var model = model
        let engines: [EngineChoice] = [.appleSpeech, .appleDictation, .typed]
        return VStack(alignment: .leading, spacing: NativeChoices.Settings.noteGap) {
            SetGroup {
                SetLine(title: "Motor") {
                    ClaySegment(options: ["Speech", "Dikte", "Yaz"],
                                selection: Binding(get: { engines.firstIndex(of: model.engine) ?? 0 }, set: { model.engine = engines[$0] }))
                }
                SetLine(title: "Ses ışığı") { VoiceStrengthRow() }
                SetLine(title: "Bot 30 Hz") { Bot30Row() }
                SetLine(title: "Hafıza (§90)") {
                    ClaySwitch(isOn: Binding(get: { model.memoryOn }, set: { model.setMemoryFlag($0) }))
                        .accessibilityIdentifier("developer.memory")
                }
                SetLine(title: "Sıralı şeyler (§93)") {
                    ClaySwitch(isOn: Binding(get: { model.relationsOn }, set: { model.setRelationsFlag($0) }))
                        .accessibilityIdentifier("developer.relations")
                }
                SetLine(title: "Düşünürken eşyalar") {
                    ThinkingPropsRow()
                }
                // §99: how the eyes close, to try every pairing on the phone.
                SetLine(title: "Kırpma, kısma") { EyeCloseRow(key: "debug.eyeBlink", fallback: .hosnut) }
                SetLine(title: "Uyku") { EyeCloseRow(key: "debug.eyeSleep", fallback: .kilIzi) }
                // §95: an 8 s wait with canned words and a canned answer (no request, nothing placed), to see it all.
                SetRow(title: "8 sn bekleme göster", value: "", chevron: false) {
                    onClose()
                    model.playWaitDemo()
                }
                .accessibilityIdentifier("developer.waitDemo")
            }
            SetNote(text: String(localized: "settings.usage \(Words.number(Double(model.session.usage.calls))) \(Words.cost(model.session.usage.totalCostUSD))")
                    + (model.session.queue.waiting.isEmpty ? "" : " " + String(localized: "settings.held \(Words.number(Double(model.session.queue.waiting.count)))")))
            SetGroup {
                ForEach(SampleDay.allCases) { day in
                    SetRow(title: Self.sampleName(day), value: model.sample == day ? "açık" : "", chevron: false) {
                        model.loadSample(day)
                        onClose()
                    }
                    .accessibilityIdentifier("sample." + day.rawValue)
                }
                if model.sample != nil {
                    SetRow(title: "Örneği kaldır", value: "", chevron: false) {
                        model.removeSample()
                        onClose()
                    }
                    .accessibilityIdentifier("sample.remove")
                }
                SetRow(title: "Galeri ve Referans", value: "", chevron: true) { showGallery = true }
            }
            SetNote(text: model.sample == nil
                    ? "Örnek gün ayrı tutulur; kendi verin değişmez. Saat, örneğin saatinden başlar."
                    : "Örnek gün açık. Kaldırınca kendi verin olduğu gibi geri gelir.")
            SetGroup {
                SetLine(title: "Geliştirici kaydı") {
                    ClaySwitch(isOn: Binding(get: { devLog }, set: { devLog = $0; DevLog.enabled = $0 }))
                }
                SetRow(title: "Tanılamayı yenile", value: "", chevron: false) { Task { diagnostics = await Self.diagnose(model) } }
            }
            VStack(alignment: .leading, spacing: Tokens.Surfaces.groupInner.gap * 2) {
                ForEach(Array(diagnostics.enumerated()), id: \.offset) { _, row in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: row.0).modifier(TextRoleModifier(role: Tokens.Text.rowMeta)).foregroundStyle(world.palette.fg3.color)
                        Text(verbatim: row.1).font(.footnote.monospaced()).foregroundStyle(world.palette.fg2.color).textSelection(.enabled)
                    }
                }
            }
            .padding(.horizontal, Tokens.Surfaces.groupInner.padding[3] + Tokens.Surfaces.heardRow.padding[1])
        }
        .task { diagnostics = await Self.diagnose(model) }
        .fullScreenCover(isPresented: Binding(get: { showGallery }, set: { showGallery = $0 })) {
            GalleryIndex()
                .overlay(alignment: .topTrailing) {
                    Button { showGallery = false } label: { Image(systemName: "xmark").padding(Tokens.Space.gutter) }
                        .accessibilityLabel(Text(verbatim: "Kapat"))
                }
        }
    }

    static func diagnose(_ model: AppModel) async -> [(String, String)] {
        await SpeechDiagnostics.report() + [("Key", model.keyShape)] + RecordingTransport.report() + traceReport(model.session.trace)
            + [("Devlog", DevLog.shared.footprint), buildStamp]
    }

    /// The last five utterances from the on-device trace (saved with the snapshot): route, ops by kind, refusals,
    /// date outcomes, calls' latency, error. No words unless the trace's own debug switch keeps them.
    static func traceReport(_ log: TraceLog) -> [(String, String)] {
        guard !log.records.isEmpty else { return [("Utterances", "none yet")] }
        return log.records.suffix(5).reversed().enumerated().map { i, r in
            let t = DateFormatter.localizedString(from: r.at, dateStyle: .none, timeStyle: .medium)
            let ops = r.ops.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
            let calls = r.calls.map { "\($0.path) \($0.latencyMs) ms" }.joined(separator: ", ")
            let tools = (r.tools ?? [:]).sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
            let d = r.dates
            return ("Utterance \(i + 1) · \(t)", [
                "route \(r.route ?? "–")", tools.isEmpty ? nil : "tools: \(tools)", "ops: \(ops.isEmpty ? "none" : ops)",
                r.rejections.isEmpty ? nil : "refused: " + r.rejections.joined(separator: ", "),
                "dates ok \(d.resolved), asked \(d.ambiguous + d.unknown), model \(d.modelFallback)",
                calls.isEmpty ? nil : calls, r.proposal.map { "proposal \($0)" },
                r.undoneAfter.map { String(format: "undone after %.0f s", $0) }, r.error.map { "error \($0)" },
                "\(r.textLength) chars, \(r.language)",
            ].compactMap { $0 }.joined(separator: " · "))
        }
    }

    /// The build on this phone (commit · build time), stamped by install_phone.sh; "local build" otherwise.
    static var buildStamp: (String, String) {
        let i = Bundle.main.infoDictionary ?? [:]
        let c = (i["OffloadCommit"] as? String) ?? "", t = (i["OffloadBuilt"] as? String) ?? ""
        return ("Build", c.isEmpty ? "local build" : "\(c) · \(t)")
    }

    static func sampleName(_ d: SampleDay) -> String {
        switch d {
        case .light: return "Hafif"
        case .full: return "Dolu"
        case .empty: return "Boş"
        case .stack9: return "Dokuzluk yığın"
        case .blank: return "Boş gün"
        }
    }
}
#endif

#if DEBUG
/// The light's voice strength, on our slider, with its number.
private struct VoiceStrengthRow: View {
    @State private var k = NativeChoices.Light.voiceStrengthNow
    var body: some View {
        HStack(spacing: 8) {
            ClaySlider(value: Binding(get: { k }, set: { k = $0; LightInputs.shared.setVoiceStrength($0) }), width: 130, range: 0...5)
            Text(verbatim: String(format: "%.1f", k)).font(.footnote.monospacedDigit()).frame(width: 28)
        }
    }
}
#endif

#if DEBUG
/// T97 #1: the bot's rig at its old 30 Hz, for him to compare in his hand (off by default; deleted after his word).
private struct Bot30Row: View {
    @AppStorage(BotRig.slowKey) private var slow = false
    var body: some View { ClaySwitch(isOn: $slow) }
}
#endif
