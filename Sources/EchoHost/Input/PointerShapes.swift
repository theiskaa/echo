import AppKit
import EchoWire

/// The pointer's shape on this Mac, named by AppKit's own cursors: whichever app shows it, matched by image and hot
/// spot. One that matches none, such as an app's own brush, is the arrow, and so is none at all.
@MainActor
enum PointerShapes {
  // Each shape's cursors, every resize cursor in each of its directions.
  private static let named: [CursorPrint: PointerShape] = {
    let ways: [NSCursor.FrameResizeDirection.Set] = [.all, .inward, .outward]
    let frames: [(NSCursor.FrameResizePosition, PointerShape)] = [
      (.left, .resizeLeftRight), (.right, .resizeLeftRight), (.top, .resizeUpDown), (.bottom, .resizeUpDown),
      (.topLeft, .resizeTopLeftBottomRight), (.bottomRight, .resizeTopLeftBottomRight),
      (.topRight, .resizeTopRightBottomLeft), (.bottomLeft, .resizeTopRightBottomLeft),
    ]
    let columns: [NSHorizontalDirection.Set] = [.left, .right, .all]
    let rows: [NSVerticalDirection.Set] = [.up, .down, .all]
    let cursors: [(NSCursor, PointerShape)] =
      [
        (.arrow, .arrow), (.iBeam, .iBeam), (.pointingHand, .pointingHand), (.openHand, .openHand),
        (.closedHand, .closedHand), (.crosshair, .crosshair), (.operationNotAllowed, .notAllowed),
        (.columnResize, .resizeLeftRight), (.rowResize, .resizeUpDown), (.zoomIn, .zoomIn), (.zoomOut, .zoomOut),
        (.dragCopy, .copy), (.dragLink, .link), (.contextualMenu, .contextualMenu),
      ]
      + columns.map { (NSCursor.columnResize(directions: $0), .resizeLeftRight) }
      + rows.map { (NSCursor.rowResize(directions: $0), .resizeUpDown) }
      + ways.flatMap { way in frames.map { (NSCursor.frameResize(position: $0, directions: way), $1) } }
    let prints = cursors.compactMap { cursor, shape in
      let print = CursorPrint(cursor)
      return print.map { ($0, shape) }
    }
    return Dictionary(prints) { first, _ in first }
  }()

  /// The shape of the cursor this Mac shows now, in any app.
  static func current() -> PointerShape {
    shape(of: NSCursor.currentSystem)
  }

  /// The shape a cursor is.
  ///
  /// - Parameter cursor: The cursor; nil, as a later macOS may give, is the arrow.
  /// - Returns: The AppKit cursor's shape it matches by image and hot spot, or the arrow.
  static func shape(of cursor: NSCursor?) -> PointerShape {
    guard let cursor, let print = CursorPrint(cursor) else {
      return .arrow
    }
    return named[print] ?? .arrow
  }
}
