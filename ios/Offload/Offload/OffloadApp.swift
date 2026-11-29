import SwiftUI

@main
struct OffloadApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(model)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
        .onChange(of: scenePhase) {
            // Back in front: re-plan works for today and retry held words.
            if scenePhase == .active { model.send(.appeared) }
        }
    }
}
