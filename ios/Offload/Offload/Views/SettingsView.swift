import SwiftUI
import OffloadKit

/// The key (Keychain only), the speech engine, what calls cost, and erasing everything.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var keyText = ""
    @State private var confirmErase = false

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
                        else if let check = model.keyCheck { Text(Words.check(check)).foregroundStyle(Theme.fg3) }
                    }
                    if model.hasKey {
                        Button(String(localized: "settings.key.remove"), role: .destructive) { model.removeKey() }
                    }
                } header: {
                    Text(String(localized: "settings.key.section"))
                } footer: {
                    Text(model.hasKey ? String(localized: "settings.key.saved") : String(localized: "settings.key.missing"))
                }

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
            .confirmationDialog(String(localized: "settings.erase.confirm"), isPresented: $confirmErase, titleVisibility: .visible) {
                Button(String(localized: "settings.erase.action"), role: .destructive) {
                    model.eraseAll()
                    dismiss()
                }
            }
        }
    }
}
