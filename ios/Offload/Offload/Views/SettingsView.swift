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
                            Text(Words.check(check) + (failed ? RecordingTransport.lastLine.map { "\n" + $0 } ?? "" : "")).foregroundStyle(Theme.fg3)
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
            .background(Theme.deep)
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
            ForEach(Array(diagnostics.enumerated()), id: \.offset) { _, row in
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: row.0).font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: row.1).font(.footnote.monospaced()).textSelection(.enabled)
                }
            }
            Button { Task { diagnostics = await SpeechDiagnostics.report() + [("Key", model.keyShape)] + RecordingTransport.report() } } label: { Text(verbatim: "Yenile") }
        } header: {
            Text(verbatim: "Tanılama · konuşma ve istek")
        }
        .task { diagnostics = await SpeechDiagnostics.report() + [("Key", model.keyShape)] + RecordingTransport.report() }
    }

    static func sampleName(_ d: SampleDay) -> String {
        switch d {
        case .light: return "Hafif"
        case .full: return "Dolu"
        case .empty: return "Boş"
        }
    }
}
#endif
