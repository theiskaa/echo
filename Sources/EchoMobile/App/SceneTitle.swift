#if os(iOS)
  import SwiftUI

  /// Gives the window's scene its title and its window's least size (``SceneTitleView``), put behind the window's
  /// content.
  struct SceneTitle: UIViewRepresentable {
    /// The scene's title; nil for the app's name.
    let title: String?

    func makeUIView(context: Context) -> SceneTitleView {
      SceneTitleView(title: title)
    }

    func updateUIView(_ view: SceneTitleView, context: Context) {
      view.title = title
    }
  }
#endif
