import AppKit
import EchoUI
import EchoViewer
import EchoWire
import UniformTypeIdentifiers

/// A press on the picture carried out of it, and the drag of promised files that takes over here when the shared Mac
/// offers what its own drag carries: it says when the pointer has left, keeps an offer that comes while the pointer is
/// back over the picture for when it leaves again (``PressCarry``), follows the pointer back over the picture so the
/// drag there follows too, and as it ends tells the shared Mac what ``DragOut`` says. A drag the window stops taking
/// input during ends there first, before everything is let go, so nothing is dropped where the pointer stopped.
final class PictureDrag: NSObject, NSDraggingSource {
  private let send: (InputMessage) -> Void
  private let onPicture: (NSPoint) -> (x: UInt16, y: UInt16)?
  // What the press is doing, and the offer kept for it with what starts its fetch.
  private var carry = PressCarry<NSEvent, (drag: DragOffered, start: @Sendable (DragDelivery) -> Void)>()
  // The last drag's promises, held past its end, as a place asks to have them kept only after the drop and AppKit
  // holds their delegate weakly; the next drag's take their place.
  private var promises: PromisedFiles?

  /// Creates it, with no press down.
  ///
  /// - Parameters:
  ///   - send: Sends input to the shared Mac, whether or not the window takes input still, as the end of a drag must
  ///     go.
  ///   - onPicture: Where a point on the screen is on the shared Mac's display, as a pointer's place, when it is over
  ///     the picture.
  init(send: @escaping (InputMessage) -> Void, onPicture: @escaping (NSPoint) -> (x: UInt16, y: UInt16)?) {
    self.send = send
    self.onPicture = onPicture
  }

  /// The primary button went down.
  ///
  /// - Parameter onPicture: Whether on the picture itself, where only a press may be carried out.
  func pressed(onPicture: Bool) {
    carry.pressed(onPicture: onPicture)
  }

  /// The pointer moved with the press: as it leaves the picture the shared Mac is told, unless an offer came while it
  /// was back over the picture, whose drag begins now.
  ///
  /// - Parameters:
  ///   - event: The move.
  ///   - point: Where the pointer is, in the view.
  ///   - picture: The part of the picture that can be seen, in the view.
  ///   - view: The view the press began in.
  func moved(_ event: NSEvent, at point: CGPoint, picture: CGRect, in view: NSView) {
    switch carry.moved(event, out: DragOut.hasLeft(point, picture: picture)) {
    case .none:
      break
    case .tellOut:
      send(.draggedOut(DraggedOut()))
    case .begin(let kept, let event):
      begin(kept.drag, at: event, from: view, start: kept.start)
    }
  }

  /// The button went up.
  ///
  /// - Returns: Whether a drag here carries the press, and lets the button go there itself as it ends.
  func released() -> Bool {
    carry.isDragging || carry.ended()
  }

  /// The shared Mac offered what its drag carries: a drag of its promised files begins under the pointer, if the
  /// press that left the picture is still held and still out of it, or once it leaves again.
  ///
  /// - Parameters:
  ///   - drag: The drag offered.
  ///   - view: The view the press began in.
  ///   - start: Starts the fetch once a place takes the drop.
  func offered(_ drag: DragOffered, from view: NSView, start: @escaping @Sendable (DragDelivery) -> Void) {
    guard NSEvent.pressedMouseButtons & 1 == 1, let event = carry.offered((drag, start)) else {
      return
    }
    begin(drag, at: event, from: view, start: start)
  }

  // A drag of the offer's promised files begins under the pointer, where the move was.
  private func begin(
    _ drag: DragOffered,
    at event: NSEvent,
    from view: NSView,
    start: @escaping @Sendable (DragDelivery) -> Void
  ) {
    let promises = PromisedFiles(drag, start: start)
    let point = view.convert(event.locationInWindow, from: nil)
    let items = zip(promises.makeProviders(), drag.items)
      .map { provider, item in
        let dragging = NSDraggingItem(pasteboardWriter: provider)
        let icon = NSWorkspace.shared.icon(for: UTType(PromiseType.identifier(for: item)) ?? .data)
        let side = ViewerLayout.draggedIcon
        let frame = CGRect(x: point.x - side / 2, y: point.y - side / 2, width: side, height: side)
        dragging.setDraggingFrame(frame, contents: icon)
        return dragging
      }
    self.promises = promises
    let session = view.beginDraggingSession(with: items, event: event, source: self)
    session.animatesToStartingPositionsOnCancelOrFail = false
  }

  /// The window stopped taking input, or the visit is being left: a drag here ends there now, before everything is
  /// let go.
  func interrupt() {
    guard carry.ended() else {
      return
    }
    DragOut.messages(for: .elsewhere)
      .forEach(send)
  }

  // Copied wherever on this Mac takes it; never into Echo, whose picture lets it drop there instead.
  func draggingSession(
    _ session: NSDraggingSession,
    sourceOperationMaskFor context: NSDraggingContext
  ) -> NSDragOperation {
    context == .outsideApplication ? .copy : []
  }

  // Back over the picture, the drag there follows the pointer.
  func draggingSession(_ session: NSDraggingSession, movedTo screenPoint: NSPoint) {
    guard carry.isDragging, let place = onPicture(screenPoint),
      let pointer = Pointer(x: place.x, y: place.y, buttons: [.left])
    else {
      return
    }
    send(.pointer(pointer))
  }

  func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
    guard carry.ended() else {
      return
    }
    // Let go over the picture, it drops there; cancelled here with Escape, the button is still down, and the drag
    // there is cancelled too.
    let letGo = NSEvent.pressedMouseButtons & 1 == 0
    let place = operation.isEmpty && letGo ? onPicture(screenPoint) : nil
    let end = place.map { DragOut.End.onPicture(x: $0.x, y: $0.y) } ?? .elsewhere
    DragOut.messages(for: end)
      .forEach(send)
  }
}
