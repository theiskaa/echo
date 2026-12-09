import EchoFront
import EchoViewer

extension VisitSurface {
  /// The stage's pane, which every visit uses in turn. This device only watches, so nothing covers the picture, no key
  /// is held and nothing is dragged out of it; the window draws each visit from what it shows.
  ///
  /// - Parameter pane: The pane.
  /// - Returns: The surface over it.
  static func stage(_ pane: StagePane) -> VisitSurface {
    VisitSurface(
      renderer: { PictureRenderer(layer: pane.metalLayer) },
      begin: { _ in pane.begin() },
      end: { pane.end() },
      newSession: { pane.newSession() },
      display: { pane.show(display: $0) },
      scale: { pane.show(scale: $0) },
      cover: { _ in },
      held: { [] },
      askForPicture: { pane.askForPicture() },
      draw: { _ in },
      endDrag: {},
      dragOut: { _, _ in }
    )
  }
}
