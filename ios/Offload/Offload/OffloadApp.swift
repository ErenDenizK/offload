import SwiftUI

@main
struct OffloadApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    private var app: some View {
        HomeView()
            .environment(model)
            .preferredColorScheme(.dark)
            .tint(Theme.accent)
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
            } else {
                app
            }
            #else
            app
            #endif
        }
        .onChange(of: scenePhase) {
            if isGallery { return }
            // Back in front: re-plan works for today and retry held words.
            if scenePhase == .active { model.send(.appeared) }
        }
    }
}
