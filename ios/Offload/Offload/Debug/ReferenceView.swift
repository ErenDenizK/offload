#if DEBUG
import SwiftUI
import WebKit

/// The Referans screen (docs/native_parity.md §4.3): the frozen prototype (bundled in debug builds only by the
/// "Bundle reference (debug)" build phase) in a web view at the Gallery's 390 × 780 size, over or beside the native
/// state, with an opacity slider. Parity is judged in the hand, not only from screenshots.
struct ReferenceView: View {
    @Environment(\.world) private var world
    let id: String
    @State private var overlay = true
    @State private var opacity = 0.5

    var body: some View {
        VStack(spacing: 0) {
            ScrollView([.horizontal, .vertical]) {
                if overlay {
                    ZStack(alignment: .topLeading) {
                        native
                        PrototypeWeb().frame(width: Gallery.canvas.width, height: Gallery.canvas.height).opacity(opacity)
                    }
                } else {
                    HStack(alignment: .top, spacing: 0) {
                        native
                        PrototypeWeb().frame(width: Gallery.canvas.width, height: Gallery.canvas.height)
                    }
                }
            }
            HStack {
                Toggle(isOn: $overlay) { Text(verbatim: "Overlay") }.fixedSize()
                Slider(value: $opacity, in: 0...1)
            }
            .padding(.horizontal, Tokens.Space.gutter)
        }
        .navigationTitle(Text(verbatim: id))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var native: some View {
        (Gallery.view(for: id) ?? AnyView(MissingState(id: id)))
            .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .topLeading)
            .background(world.room.deep.color)
            .clipped()
    }
}

/// The bundled prototype in a WKWebView. The page sizes itself to the view (its phone area is 390 × 780).
struct PrototypeWeb: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView {
        let v = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        v.isOpaque = false
        v.scrollView.isScrollEnabled = false
        if let url = Bundle.main.url(forResource: "prototype_v13", withExtension: "html") {
            v.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else {
            v.loadHTMLString("<body style='color:#ad9fae;font:14px -apple-system'>prototype_v13.html is not bundled (Release build?)</body>", baseURL: nil)
        }
        return v
    }
    func updateUIView(_ v: WKWebView, context: Context) {}
}
#endif
