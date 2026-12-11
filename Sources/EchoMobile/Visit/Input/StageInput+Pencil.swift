import CoreGraphics
import EchoWire

extension StageInput {
  /// The Pencil's tip touched the picture: the primary button goes down there, in either mode, counted with a
  /// trackpad's reach, as a tip lands as exactly as a pointer. A stroke drags with it held, and the lift lets it up.
  ///
  /// - Parameters:
  ///   - point: Where it touched, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When.
  /// - Returns: Where the Mac's pointer is now, which Trackpad mode's drawn pointer jumps to; nil while watching.
  @discardableResult
  func pencilPressed(at point: CGPoint, in picture: CGSize, time: Duration) -> TouchInput.Place? {
    let start = press(Click.primary, at: point, in: picture, time: time, by: .touch, reach: ClickCount.pointerReach)
    return start == .watching ? nil : place(point, in: picture)
  }

  /// The Pencil hovers over the picture, or its tip drags: the Mac's pointer goes there, with no click, so the Mac's
  /// hover states show before the tip lands. It is touch, as a finger is.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: Where the Mac's pointer is now, which Trackpad mode's drawn pointer follows; nil while watching.
  @discardableResult
  func pencilMoved(to point: CGPoint, in picture: CGSize) -> TouchInput.Place? {
    note(.touch)
    move(to: point, in: picture)
    return controlling ? place(point, in: picture) : nil
  }

  /// The Pencil was squeezed to click: the secondary button goes down and up there.
  ///
  /// - Parameters:
  ///   - point: Where it clicks, in the picture's own points (``SqueezeRule``).
  ///   - picture: The picture's size.
  ///   - time: When.
  /// - Returns: Where the Mac's pointer is now, which Trackpad mode's drawn pointer jumps to; nil while watching.
  @discardableResult
  func pencilSqueezed(at point: CGPoint, in picture: CGSize, time: Duration) -> TouchInput.Place? {
    let start = press(Click.secondary, at: point, in: picture, time: time, by: .touch, reach: ClickCount.pointerReach)
    release(Click.secondary, at: point, in: picture)
    return start == .watching ? nil : place(point, in: picture)
  }
}
