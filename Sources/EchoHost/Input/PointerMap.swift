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
    let across = Double(x) / Pointer.scale * display.width
    let down = Double(y) / Pointer.scale * display.height
    return CGPoint(
      x: display.minX + min(display.width - inside, across),
      y: display.minY + min(display.height - inside, down)
    )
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
