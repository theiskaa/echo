import CoreGraphics
import EchoWire

/// Where a pointer position from the viewer lands on this Mac: a fraction of the shown display, in its global points,
/// kept to a fraction of a point so a one-point target is hit.
enum PointerMap {
  // Just inside the far edges: a point on them belongs to the next display.
  private static let inside = 0.01

  /// The point on screen, or nil for a display that isn't there.
  ///
  /// - Parameters:
  ///   - x: Across the display, 0 to 65,535.
  ///   - y: Down the display, 0 to 65,535.
  ///   - display: The display's bounds in global points.
  /// - Returns: The point, inside the display.
  static func point(x: UInt16, y: UInt16, on display: CGRect) -> CGPoint? {
    guard !display.isEmpty else {
      return nil
    }
    let across = Pointer.share(x) * display.width
    let down = Pointer.share(y) * display.height
    return CGPoint(
      x: display.minX + min(display.width - inside, across),
      y: display.minY + min(display.height - inside, down)
    )
  }

  /// Where a point on screen is across and down a display, as the viewer's pointer says it: the way back from
  /// ``point(x:y:on:)``.
  ///
  /// - Parameters:
  ///   - point: The point, in global points.
  ///   - display: The display's bounds in global points.
  /// - Returns: The position, 0 to 65,535 each way; nil for a point off the display, or a display that isn't there.
  static func position(of point: CGPoint, on display: CGRect) -> (x: UInt16, y: UInt16)? {
    guard !display.isEmpty, display.contains(point) else {
      return nil
    }
    let x = Pointer.position((point.x - display.minX) / display.width)
    let y = Pointer.position((point.y - display.minY) / display.height)
    return (x, y)
  }

  /// Where the pointer goes so it is on the display shown: its last place there, or the display's middle.
  ///
  /// - Parameters:
  ///   - display: The display's bounds in global points.
  ///   - pointer: Where the pointer is now, in global points.
  ///   - last: Where the viewer last put it, if anywhere.
  /// - Returns: The point; nil while the pointer is on the display already, or no display is shown.
  static func onto(_ display: CGRect, from pointer: CGPoint, last: CGPoint?) -> CGPoint? {
    guard !display.isEmpty, !display.contains(pointer) else {
      return nil
    }
    if let last, display.contains(last) {
      return last
    }
    return CGPoint(x: display.midX, y: display.midY)
  }
}
