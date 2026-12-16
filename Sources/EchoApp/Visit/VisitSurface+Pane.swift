import AppKit
import EchoFront
import EchoViewer

extension VisitSurface {
  /// The main window's pane, which every visit uses in turn. Held keys repeat at the other Mac's own pace, this Mac's
  /// pointer takes the other Mac's pointer's shape over the picture while controlling, and the other Mac's focus
  /// reaches the pane, which keeps its caret in sight at 100% and zooms to type there. The picture last drawn is kept
  /// for the open Mac's still, of whichever generation the pane drew last, and both go as the visit ends.
  ///
  /// - Parameters:
  ///   - pane: The pane.
  ///   - drawn: What keeps the picture last drawn.
  ///   - still: The open Mac's still, made of it.
  /// - Returns: The surface over it.
  static func pane(_ pane: PicturePane, keeping drawn: DrawnPicture, still: LiveStill) -> VisitSurface {
    VisitSurface(
      renderer: { PictureRenderer(layer: pane.metalLayer) { [drawn] in drawn.drew($0, $1) } },
      begin: {
        pane.begin($0)
        still.showsEvery()
      },
      end: {
        pane.end()
        drawn.forget()
        still.forget()
      },
      newSession: {
        pane.newSession()
        drawn.newSession()
      },
      display: { pane.show(display: $0) },
      scale: { pane.show(scale: $0) },
      cover: { pane.cover($0) },
      held: { InputMapping.modifiers(NSEvent.modifierFlags) },
      askForPicture: { pane.askForPicture() },
      draw: { pane.apply($0) },
      endDrag: { pane.endDrag() },
      dragOut: { pane.drag($0, start: $1) },
      keyRepeat: { pane.keyRepeat = $0 },
      pointerShape: { pane.pointerShape = $0 },
      focus: { pane.heard($0) }
    )
  }
}
