import SwiftUI
import OffloadKit

/// The key (Keychain only), the speech engine, what calls cost, and erasing everything.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var keyText = ""
    @State private var confirmErase = false
    #if DEBUG
    @State private var showGallery = false
    @State private var diagnostics: [(String, String)] = []
    @State private var devLog = DevLog.enabled
    #endif

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            Form {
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
                            // The words first; the HTTP line only when it failed (what to read to the lead).
                            let failed: Bool = { if case .valid = check { return false } else { return true } }()
                            Text(Words.check(check) + (failed ? RecordingTransport.lastLine.map { "\n" + $0 } ?? "" : "")).foregroundStyle(.secondary)
                        }
                    }
                    if model.hasKey {
                        Button(String(localized: "settings.key.remove"), role: .destructive) { model.removeKey() }
                    }
                } header: {
                    Text(String(localized: "settings.key.section"))
                } footer: {
                    Text(model.hasKey ? String(localized: "settings.key.saved") : String(localized: "settings.key.missing"))
                }

                #if DEBUG
                debugSection
                #endif

                Section {
                    Picker(String(localized: "settings.engine.label"), selection: $model.engine) {
                        Text(String(localized: "settings.engine.appleSpeech")).tag(EngineChoice.appleSpeech)
                        Text(String(localized: "settings.engine.appleDictation")).tag(EngineChoice.appleDictation)
                        Text(String(localized: "settings.engine.typed")).tag(EngineChoice.typed)
                    }
                } footer: {
                    Text(String(localized: "settings.privacy"))
                }

                Section {
                    let usage = model.session.usage
                    Text(String(localized: "settings.usage \(Words.number(Double(usage.calls))) \(Words.cost(usage.totalCostUSD))"))
                    if !model.session.queue.waiting.isEmpty {
                        Text(String(localized: "settings.held \(Words.number(Double(model.session.queue.waiting.count)))"))
                    }
                }

                Section {
                    Button(String(localized: "settings.erase"), role: .destructive) { confirmErase = true }
                }
            }
            .scrollContentBackground(.hidden)
            .background(model.world.room.deep.color)
            .navigationTitle(String(localized: "settings.title"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "settings.close")) { dismiss() }
                }
            }
            #if DEBUG
            .fullScreenCover(isPresented: $showGallery) {
                GalleryIndex()
                    .overlay(alignment: .topTrailing) {
                        Button { showGallery = false } label: {
                            Image(systemName: "xmark").padding(Tokens.Space.gutter)
                        }
                        .accessibilityLabel(Text(verbatim: "Kapat"))
                    }
            }
            #endif
            .confirmationDialog(String(localized: "settings.erase.confirm"), isPresented: $confirmErase, titleVisibility: .visible) {
                Button(String(localized: "settings.erase.action"), role: .destructive) {
                    model.eraseAll()
                    dismiss()
                }
            }
        }
    }
}

#if DEBUG
extension SettingsView {
    /// Debug builds only ("geliştirici modu"): the prototype's fake days, kept apart from his own data, and the
    /// Gallery with its Referans screen. Developer words, not app copy: written here, not in the catalog.
    @ViewBuilder var debugSection: some View {
        Section {
            ForEach(SampleDay.allCases) { day in
                Button {
                    model.loadSample(day)
                    dismiss()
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
                    dismiss()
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
