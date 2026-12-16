import AppKit
import EchoFront
import EchoViewer

extension VisitSurface {
  /// The main window's pane, which every visit uses in turn. Held keys repeat at the other Mac's own pace, this Mac's
  /// pointer takes the other Mac's pointer's shape over the picture while controlling, and the other Mac's focus
  /// reaches the pane, which keeps its caret in sight at 100% and zooms to type there. Each new generation of the
  /// picture is placed on the pane, which stands its layer over the part of the display it shows while zoomed.
  ///
  /// - Returns: The surface over it.
  static func pane(_ pane: PicturePane) -> VisitSurface {
    VisitSurface(
      renderer: {
        var renderer = PictureRenderer(layer: pane.metalLayer)
        renderer?.drew = { [drawn = pane.placing.drawn] in drawn.drew($0, $1) }
        return renderer
      },
      begin: { pane.begin($0) },
      end: { pane.end() },
      newSession: { pane.newSession() },
      display: { pane.show(display: $0) },
      scale: { pane.show(scale: $0) },
      cover: { pane.cover($0) },
      held: { InputMapping.modifiers(NSEvent.modifierFlags) },
      askForPicture: { pane.askAgain() },
      draw: { pane.apply($0) },
      endDrag: { pane.endDrag() },
      dragOut: { pane.drag($0, start: $1) },
      keyRepeat: { pane.keyRepeat = $0 },
      pointerShape: { pane.pointerShape = $0 },
      focus: { pane.heard($0) },
      started: { await pane.started($0) },
      sessionPictures: { pane.placing.drawn.newSession() }
    )
  }
}
