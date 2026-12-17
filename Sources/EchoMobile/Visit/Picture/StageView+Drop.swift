#if os(iOS)
  import UIKit

  extension StageView: UIDropInteractionDelegate {
    /// Files and photos another app drags onto the picture, beside Echo or across apps: while they are over the picture
    /// its edge lights where they would go, or its note says why not, and let go there they go to the Mac at that
    /// point, as a press there would land (``StagePointer/place(_:in:)``), as from a Mac. A drag of Echo's own, or of
    /// nothing Echo takes, as a link or a piece of text, is never taken.
    func addDrops() {
      addInteraction(UIDropInteraction(delegate: self))
    }

    func dropInteraction(_ interaction: UIDropInteraction, canHandle session: any UIDropSession) -> Bool {
      session.localDragSession == nil && ItemDrop.takes(items(of: session))
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: any UIDropSession)
      -> UIDropProposal
    {
      let over = dropPlace(session) != nil
      let takes = pane?.events.dragging(over) ?? false
      return UIDropProposal(operation: takes ? .copy : over ? .forbidden : .cancel)
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidExit session: any UIDropSession) {
      _ = pane?.events.dragging(false)
    }

    func dropInteraction(_ interaction: UIDropInteraction, sessionDidEnd session: any UIDropSession) {
      _ = pane?.events.dragging(false)
    }

    func dropInteraction(_ interaction: UIDropInteraction, performDrop session: any UIDropSession) {
      guard let place = dropPlace(session) else {
        _ = pane?.events.dragging(false)
        return
      }
      pane?.events.dropped(place.x, place.y, items(of: session))
    }

    // Where on the Mac's display the drag is, as a press at the same place would land; nil off the picture.
    private func dropPlace(_ session: any UIDropSession) -> (x: UInt16, y: UInt16)? {
      guard onPicture(session.location(in: self)) else {
        return nil
      }
      let point = PinchTransform.point(
        under: session.location(in: canvas),
        of: CATransform3DGetAffineTransform(canvas.layer.sublayerTransform),
        size: canvas.bounds.size
      )
      return StagePointer.place(point, in: canvas.bounds.size)
    }

    // What the drag holds, as the items another app hands Echo.
    private func items(of session: any UIDropSession) -> [HandedItem] {
      session.items.map { HandedItem.live($0.itemProvider) }
    }
  }
#endif
