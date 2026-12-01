import SwiftUI
import OffloadKit

/// Settings (§60, D81 #1–3; sketches/settings/skeleton.html): the stage becomes settings, full height; a short list,
/// each row saying its state and opening a full page. The look is plain for now: the themed look comes later on this
/// structure. Copy from the skeleton.
struct SettingsView: View {
    var onClose: () -> Void = {}
    @Environment(AppModel.self) private var model
    @State private var showPicker = false
    #if DEBUG
    @State var showGallery = false
    @State var diagnostics: [(String, String)] = []
    @State var devLog = DevLog.enabled
    #endif
    @AppStorage(SettingsKey.botName) private var botName = ""
    @AppStorage(SettingsKey.notifyAsk) private var notifyAsk = false
    @AppStorage(SettingsKey.speechLanguage) private var speechLanguage = SettingsKey.turkish

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button { showPicker = true } label: {
                        HStack(spacing: 6) {
                            row(String(localized: "settings.ortam"), value: "\(model.worldID.name) · \(World.stopName(model.worldID, model.fullness))")
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.ortam")
                    NavigationLink { BotPage() } label: {
                        row(String(localized: "settings.bot"), value: botName.isEmpty ? String(localized: "settings.bot.unnamed") : botName)
                    }
                    NavigationLink { KnowsPage() } label: {
                        row(String(localized: "settings.knows"), value: String(localized: "settings.knows.none"))
                    }
                    NavigationLink { NotifyPage() } label: {
                        row(String(localized: "settings.notify"), value: notifyAsk ? String(localized: "settings.notify.on") : String(localized: "settings.notify.off"))
                    }
                    NavigationLink { SoundPage() } label: {
                        row(String(localized: "settings.sound"), value: speechLanguage == SettingsKey.english ? "English" : "Türkçe")
                    }
                    NavigationLink { DataPage(onErased: onClose) } label: {
                        row(String(localized: "settings.data"), value: String(localized: "settings.data.here"))
                    }
                    #if DEBUG
                    NavigationLink { developerPage } label: {
                        row(String(localized: "settings.developer"), value: model.engine == .typed ? "typed" : "speech")
                    }
                    #endif
                } footer: {
                    Text(String(localized: "settings.longpress"))
                }
            }
            .scrollContentBackground(.hidden)
            .background(model.world.room.deep.color.ignoresSafeArea())
            .navigationTitle(String(localized: "settings.title"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "settings.done")) { onClose() }
                }
            }
        }
        .fullScreenCover(isPresented: $showPicker) { WorldPicker(onDone: { showPicker = false }) }
        #if DEBUG
        .onAppear { if UserDefaults.standard.string(forKey: "open") == "picker" { showPicker = true } }   // -open picker
        #endif
    }

    private func row(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.primary)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }
}

/// Stored settings (UserDefaults). The speech language is read by the speech engine; sounds and haptics by Feedback.
enum SettingsKey {
    static let botName = "settings.botName"
    static let botTalk = "settings.botTalk"
    static let notifyAsk = "settings.notifyAsk"
    static let speechLanguage = "settings.speechLanguage"
    static let sounds = "settings.sounds"
    static let haptics = "settings.haptics"
    static let turkish = "tr-TR", english = "en-US"
    /// On unless turned off.
    static func on(_ key: String) -> Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }
}

/// Bot: a name (optional; nothing uses it yet), how much it talks (stored; the assistant does not read it yet), and
/// the Claude key, outside the developer section (the onboarding's "Sonra" branch needs a way in).
private struct BotPage: View {
    @Environment(AppModel.self) private var model
    @AppStorage(SettingsKey.botName) private var botName = ""
    @AppStorage(SettingsKey.botTalk) private var botTalk = 1
    var body: some View {
        List {
            Section {
                HStack {
                    Text(String(localized: "settings.bot.name"))
                    TextField(String(localized: "settings.bot.unnamed"), text: $botName)
                        .multilineTextAlignment(.trailing)
                        .onChange(of: botName) { if botName.count > 16 { botName = String(botName.prefix(16)) } }
                }
                Picker(String(localized: "settings.bot.talk"), selection: $botTalk) {
                    Text(String(localized: "settings.bot.talk.less")).tag(0)
                    Text(String(localized: "settings.bot.talk.usual")).tag(1)
                }
                NavigationLink { KeyPage() } label: {
                    HStack {
                        Text(String(localized: "settings.key.section"))
                        Spacer()
                        Text(model.hasKey ? String(localized: "settings.key.on") : String(localized: "settings.key.off")).foregroundStyle(.secondary)
                    }
                }
            } footer: {
                Text(String(localized: "settings.bot.note"))
            }
        }
        .settingsPage(String(localized: "settings.bot"))
    }
}

/// The Claude key (Keychain only): save, test, remove.
private struct KeyPage: View {
    @Environment(AppModel.self) private var model
    @State private var keyText = ""
    var body: some View {
        List {
            Section {
                SecureField(String(localized: "settings.key.label"), text: $keyText, prompt: Text(verbatim: "sk-ant-…"))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button(String(localized: "settings.key.save")) {
                    model.saveKey(keyText)
                    keyText = ""
                }
                .disabled(keyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                HStack {
                    Button(String(localized: "settings.key.test")) { model.checkKey() }
                        .disabled(!model.hasKey || model.isChecking)
                    Spacer()
                    if model.isChecking { ProgressView() }
                    else if let check = model.keyCheck {
                        let failed: Bool = { if case .valid = check { return false } else { return true } }()
                        Text(Words.check(check) + (failed ? RecordingTransport.lastLine.map { "\n" + $0 } ?? "" : "")).foregroundStyle(.secondary)
                    }
                }
                if model.hasKey {
                    Button(String(localized: "settings.key.remove"), role: .destructive) { model.removeKey() }
                }
            } footer: {
                Text(model.hasKey ? String(localized: "settings.key.saved") : String(localized: "settings.key.missing"))
            }
        }
        .settingsPage(String(localized: "settings.key.section"))
    }
}

/// What the bot knows about him. There is no store of facts yet: the page says so.
private struct KnowsPage: View {
    var body: some View {
        List {
            Section {
                Text(String(localized: "settings.knows.empty")).foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "settings.knows.note"))
            }
        }
        .settingsPage(String(localized: "settings.knows"))
    }
}

/// Notifications: off to begin with; the two examples show how it would ask. Stored; nothing sends one yet.
private struct NotifyPage: View {
    @AppStorage(SettingsKey.notifyAsk) private var notifyAsk = false
    var body: some View {
        List {
            Section {
                Toggle(String(localized: "settings.notify.ask"), isOn: $notifyAsk)
            } footer: {
                Text(String(localized: "settings.notify.note"))
            }
            Section {
                example("18:40", String(localized: "settings.notify.ex1"))
                example("08:55", String(localized: "settings.notify.ex2"))
            }
            .opacity(notifyAsk ? 1 : 0.4)
        }
        .settingsPage(String(localized: "settings.notify"))
    }

    private func example(_ time: String, _ line: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: time).font(.caption).foregroundStyle(.secondary)
            Text(line)
        }
    }
}

/// The language he speaks (the speech engine's locale), sounds and haptics (Feedback).
private struct SoundPage: View {
    @AppStorage(SettingsKey.speechLanguage) private var speechLanguage = SettingsKey.turkish
    @AppStorage(SettingsKey.sounds) private var sounds = true
    @AppStorage(SettingsKey.haptics) private var haptics = true
    var body: some View {
        List {
            Section {
                Picker(String(localized: "settings.sound.language"), selection: $speechLanguage) {
                    Text(verbatim: "Türkçe").tag(SettingsKey.turkish)
                    Text(verbatim: "English").tag(SettingsKey.english)
                }
            } footer: {
                Text(String(localized: "settings.sound.note"))
            }
            Section {
                Toggle(String(localized: "settings.sound.sounds"), isOn: $sounds)
                Toggle(String(localized: "settings.sound.haptics"), isOn: $haptics)
            }
        }
        .settingsPage(String(localized: "settings.sound"))
    }
}

/// His data: everything stays on this phone. Export to a file (the share sheet); erase everything with a sentence
/// and a hold.
private struct DataPage: View {
    var onErased: () -> Void
    @Environment(AppModel.self) private var model
    @State private var erasing = false
    @State private var held = false
    var body: some View {
        List {
            Section {
                ShareLink(item: model.exportFile(), preview: SharePreview(String(localized: "settings.data.file"))) {
                    HStack {
                        Text(String(localized: "settings.data.export"))
                        Spacer()
                        Text(String(localized: "settings.data.export.action")).foregroundStyle(.secondary)
                    }
                }
                Button { erasing.toggle() } label: {
                    HStack {
                        Text(String(localized: "settings.data.erase")).foregroundStyle(.primary)
                        Spacer()
                        Text(erasing ? String(localized: "settings.data.erase.cancel") : String(localized: "settings.data.erase.action")).foregroundStyle(.secondary)
                    }
                }
                if erasing {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "settings.data.erase.sentence")).font(.footnote).foregroundStyle(.secondary)
                        Text(String(localized: "settings.data.erase.hold"))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Color.red.opacity(held ? 0.35 : 0.15)))
                            .onLongPressGesture(minimumDuration: 1.5, pressing: { held = $0 }) {
                                model.eraseAll()
                                onErased()
                            }
                    }
                }
            } header: {
                Text(String(localized: "settings.data.note"))
            }
        }
        .settingsPage(String(localized: "settings.data"))
    }
}

extension View {
    /// A settings page: its title, on the world's ground.
    func settingsPage(_ title: String) -> some View { modifier(SettingsPage(title: title)) }
}

private struct SettingsPage: ViewModifier {
    let title: String
    @Environment(AppModel.self) private var model
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(model.world.room.deep.color.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }
}

#if DEBUG
extension SettingsView {
    /// Geliştirici (developer builds only): the speech engine, what calls cost, the sample days, the Ortam controls,
    /// the developer log and its diagnostics.
    var developerPage: some View {
        @Bindable var model = model
        return List {
            Section {
                Picker(String(localized: "settings.engine.label"), selection: $model.engine) {
                    Text(String(localized: "settings.engine.appleSpeech")).tag(EngineChoice.appleSpeech)
                    Text(String(localized: "settings.engine.appleDictation")).tag(EngineChoice.appleDictation)
                    Text(String(localized: "settings.engine.typed")).tag(EngineChoice.typed)
                }
                let usage = model.session.usage
                Text(String(localized: "settings.usage \(Words.number(Double(usage.calls))) \(Words.cost(usage.totalCostUSD))"))
                if !model.session.queue.waiting.isEmpty {
                    Text(String(localized: "settings.held \(Words.number(Double(model.session.queue.waiting.count)))"))
                }
            } footer: {
                Text(String(localized: "settings.privacy"))
            }
            Section {
                Toggle(isOn: Binding(get: { WorldPicker.horizontalSlider }, set: { WorldPicker.horizontalSlider = $0 })) {
                    Text(verbatim: "Ortam seçici: yatay doluluk")
                }
            } footer: {
                Text(verbatim: "Kapalıyken doluluk botun üstünde dikey durur (varsayılan).")
            }
            debugSection
        }
        .settingsPage(String(localized: "settings.developer"))
        .fullScreenCover(isPresented: Binding(get: { showGallery }, set: { showGallery = $0 })) {
            GalleryIndex()
                .overlay(alignment: .topTrailing) {
                    Button { showGallery = false } label: { Image(systemName: "xmark").padding(Tokens.Space.gutter) }
                        .accessibilityLabel(Text(verbatim: "Kapat"))
                }
        }
    }

    /// Debug builds only ("geliştirici modu"): the prototype's fake days, kept apart from his own data, and the
    /// Gallery with its Referans screen. Developer words, not app copy: written here, not in the catalog.
    @ViewBuilder var debugSection: some View {
        Section {
            ForEach(SampleDay.allCases) { day in
                Button {
                    model.loadSample(day)
                    onClose()
                } label: {
                    HStack {
                        Text(verbatim: Self.sampleName(day))
                        Spacer()
                        if model.sample == day { Image(systemName: "checkmark") }
                    }
                }
            }
            if model.sample != nil {
                Button(role: .destructive) {
                    model.removeSample()
                    onClose()
                } label: { Text(verbatim: "Örneği kaldır") }
            }
            Button { showGallery = true } label: { Text(verbatim: "Galeri ve Referans") }
        } header: {
            Text(verbatim: "Geliştirici · Örnek gün yükle")
        } footer: {
            Text(verbatim: model.sample == nil
                 ? "Örnek gün ayrı tutulur; kendi verin değişmez. Saat, örneğin saatinden başlar."
                 : "Örnek gün açık. Kaldırınca kendi verin olduğu gibi geri gelir.")
        }
        Section {
            // Worlds step 2 (docs/handoff/WORLDS.md §5): a plain slider until the settings look brings the real
            // control; every colour and the light's numbers follow it live.
            @Bindable var model = model
            // Step 3: the world itself (an instant change for now: the cross-fade of two lights is step 5).
            Picker(selection: $model.worldID) {
                Text(verbatim: "Taş").tag(WorldID.stone)
                Text(verbatim: "Su").tag(WorldID.water)
            } label: { Text(verbatim: "Dünya") }
            .pickerStyle(.segmented)
            Slider(value: $model.fullness, in: 0...1)
            HStack {
                ForEach(World.stops(model.worldID), id: \.at) { st in
                    Button { withAnimation(Anim.spring(Tokens.Motion.stack)) { model.fullness = st.at } } label: {
                        Text(verbatim: st.name).font(.footnote)
                    }
                    .buttonStyle(.borderless)
                    if st.at < 1 { Spacer() }
                }
            }
            Text(verbatim: String(format: "%.2f", model.fullness)).font(.footnote.monospaced()).foregroundStyle(.secondary)
        } header: {
            Text(verbatim: "Geliştirici · Ortam: dünya, doluluk")
        }
        Section {
            // Every request and response body and one bundle per turn, on this phone only (never headers, never the
            // repo): Application Support/Offload/devlog, pulled with the command in BUILD_LOG.md.
            Toggle(isOn: $devLog) { Text(verbatim: "Geliştirici kaydı") }
                .onChange(of: devLog) { DevLog.enabled = devLog }
            ForEach(Array(diagnostics.enumerated()), id: \.offset) { _, row in
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: row.0).font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: row.1).font(.footnote.monospaced()).textSelection(.enabled)
                }
            }
            Button { Task { diagnostics = await SpeechDiagnostics.report() + [("Key", model.keyShape)] + RecordingTransport.report() + Self.traceReport(model.session.trace) + [("Devlog", DevLog.shared.footprint), Self.buildStamp] } } label: { Text(verbatim: "Yenile") }
        } header: {
            Text(verbatim: "Tanılama · konuşma ve istek")
        }
        .task { diagnostics = await SpeechDiagnostics.report() + [("Key", model.keyShape)] + RecordingTransport.report() + Self.traceReport(model.session.trace) + [("Devlog", DevLog.shared.footprint), Self.buildStamp] }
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
        }
    }
}
#endif
