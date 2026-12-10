import SwiftUI

@main
struct OffloadApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    private var app: some View {
        HomeView()
            .environment(model)
            .environment(\.world, model.shownWorld)
            .environment(\.worldFade, model.shownFade)
            .preferredColorScheme(.dark)
            .tint(model.world.palette.accent.color)
    }

    private var isGallery: Bool {
        #if DEBUG
        return Gallery.requested != nil
        #else
        return false
        #endif
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let id = Gallery.requested {
                GalleryRoot(id: id).preferredColorScheme(.dark)
                    .environment(\.world, Gallery.world)
                    .environment(\.botStill, ProcessInfo.processInfo.arguments.contains("-botStill") || (!id.hasPrefix("perf.") && !id.hasPrefix("app.")))
            } else {
                app
            }
            #else
            app
            #endif
        }
        .onChange(of: scenePhase) {
            #if DEBUG
            if scenePhase == .active { VoiceOverProbe.runIfAsked() }
            #endif
            if scenePhase == .active, ProcessInfo.processInfo.arguments.contains("-speechDiag") {
                Task { for (k, v) in await SpeechDiagnostics.report() { print("SPEECHDIAG \(k): \(v)") } }
            }
            #if DEBUG
            if scenePhase == .active, ProcessInfo.processInfo.arguments.contains("-speechTest") {
                // Starts the engine as the stage does, listens 4 s, prints what happened (diagnosis on the phone).
                Task {
                    let e = AppleSpeechEngine(model: .speech) { print("SPEECHTEST downloading: \($0)") }
                    do {
                        let stream = try await e.start()
                        print("SPEECHTEST started")
                        Task { for await u in stream { print("SPEECHTEST update: \(u)") } }
                        try? await Task.sleep(for: .seconds(4))
                        await e.stop()
                        print("SPEECHTEST stopped; last error: \(SpeechDiagnostics.lastError ?? "none")")
                    } catch {
                        print("SPEECHTEST failed: \(error); last error: \(SpeechDiagnostics.lastError ?? "none")")
                    }
                }
            }
            #endif
            if isGallery { return }
            // Back in front: re-plan works for today and retry held words.
            if scenePhase == .active { model.reloadIfWaiting(); model.send(.appeared) }
            // Backgrounded mid-dictation: the words heard so far finish the utterance (nothing said is lost).
            if scenePhase == .background { model.finishIfListening() }
        }
    }
}
