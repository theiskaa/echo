import EchoFront
import EchoViewer

extension VisitSurface {
  /// The stage's pane, which every visit uses in turn. The list of Macs over the picture covers it, which the visit
  /// is told, so nothing goes to the Mac meanwhile; the stage draws nothing over the picture itself. This device only
  /// watches, so no key is held and nothing is dragged out of it.
  ///
  /// - Parameter pane: The pane.
  /// - Returns: The surface over it.
  static func stage(_ pane: StagePane) -> VisitSurface {
    VisitSurface(
      renderer: { PictureRenderer(layer: pane.metalLayer) },
      begin: { pane.begin($0) },
      end: { pane.end() },
      newSession: { pane.newSession() },
      display: { pane.show(display: $0) },
      scale: { pane.show(scale: $0) },
      cover: { _ in },
      held: { [] },
      askForPicture: { pane.askForPicture() },
      draw: { pane.draw($0) },
      endDrag: {},
      dragOut: { _, _ in }
    )
  }
}
