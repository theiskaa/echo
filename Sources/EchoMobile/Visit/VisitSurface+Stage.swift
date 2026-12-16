import EchoFront
import EchoViewer

extension VisitSurface {
  /// The stage's pane, which every visit uses in turn. What covers the picture, the list of Macs or Settings, is told
  /// to the visit, so nothing goes to the Mac meanwhile. The modifiers held are those of the modifier keys the stage
  /// saw go down. The Mac's pointer's shape reaches the pointer Trackpad mode draws, as fingers leave no pointer of
  /// the iPad's own. Held keys repeat at the Mac's own pace. The Mac's focus reaches the pane, whose on-screen keyboard
  /// follows the Mac's text fields. Each new generation of the picture stands the layer over the part it shows before
  /// it draws, the picture last drawn kept for the still that stands meanwhile. Nothing is dragged out of it.
  ///
  /// - Returns: The surface over it.
  static func stage(_ pane: StagePane) -> VisitSurface {
    VisitSurface(
      renderer: {
        var renderer = PictureRenderer(layer: pane.metalLayer)
        renderer?.drew = { [drawn = pane.drawn] in drawn.drew($0, $1) }
        return renderer
      },
      begin: { pane.begin($0) },
      end: { pane.end() },
      newSession: { pane.newSession() },
      display: { pane.show(display: $0) },
      scale: { pane.show(scale: $0) },
      cover: { pane.cover($0) },
      held: { pane.input.keys.heldModifiers },
      askForPicture: { pane.askAgain() },
      draw: { pane.draw($0) },
      endDrag: {},
      dragOut: { _, _ in },
      keyRepeat: { pane.input.keys.pace = $0 },
      pointerShape: { pane.showPointer($0) },
      focus: { pane.heard($0) },
      started: { await pane.started($0) },
      sessionPictures: { pane.drawn.newSession() }
    )
  }
}
