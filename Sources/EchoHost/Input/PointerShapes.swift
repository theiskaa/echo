import AppKit
import EchoWire

/// The pointer's shape on this Mac, named by AppKit's own cursors: whichever app shows it, matched by look, as macOS
/// draws a cursor at the pointer size set and the screen's scale. One that matches none, such as an app's own brush, is
/// the arrow, and so is none at all.
@MainActor
enum PointerShapes {
  // A cursor as compared: its image drawn into a small raster, and its hot spot as a place on that raster, so a cursor
  // drawn larger has the same.
  private struct Look {
    // The raster's side, in pixels.
    static let side = 24

    let hotSpot: CGPoint
    let pixels: [UInt8]

    init?(_ cursor: NSCursor) {
      let size = cursor.image.size
      let side = Self.side
      // Unsafe: no pointer is passed, so the context allocates the pixels and owns them.
      guard size.width > 0, size.height > 0,
        let context = unsafe CGContext(
          data: nil,
          width: side,
          height: side,
          bitsPerComponent: 8,
          bytesPerRow: side * 4,
          space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
      else {
        return nil
      }
      context.interpolationQuality = .high
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
      cursor.image.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
      NSGraphicsContext.restoreGraphicsState()
      guard let data = context.makeImage()?.dataProvider?.data as Data? else {
        return nil
      }
      hotSpot = CGPoint(
        x: round(cursor.hotSpot.x / size.width * Double(side)),
        y: round(cursor.hotSpot.y / size.height * Double(side))
      )
      pixels = Array(data)
    }

    // The sum of every channel's difference.
    func distance(to other: Look) -> Int {
      zip(pixels, other.pixels)
        .reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
    }
  }

  // How far a cursor may look from AppKit's own and still be it. Each of AppKit's cursors, redrawn from 33 to 100
  // pixels wide or at 1.5 and 2 times its size, was at most 17,200 from its own on macOS 26.2, and nearer its own than
  // any other with the same hot spot; a cursor that fills its image is hundreds of thousands away.
  private static let farthest = 24_000

  // Each shape's cursors, every resize cursor in each of its directions.
  private static let named: [(look: Look, shape: PointerShape)] = {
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
    return cursors.compactMap { cursor, shape in
      let look = Look(cursor)
      return look.map { ($0, shape) }
    }
  }()

  /// The shape of the cursor this Mac shows now, in any app.
  static func current() -> PointerShape {
    shape(of: NSCursor.currentSystem)
  }

  /// The shape a cursor is.
  ///
  /// - Parameter cursor: The cursor; nil, as a later macOS may give, is the arrow.
  /// - Returns: The shape of the AppKit cursor with the same hot spot, scaled to its size, that it looks nearest, if
  ///   near enough; otherwise the arrow.
  static func shape(of cursor: NSCursor?) -> PointerShape {
    guard let cursor, let look = Look(cursor) else {
      return .arrow
    }
    let nearest = named.filter { $0.look.hotSpot == look.hotSpot }
      .map { (distance: $0.look.distance(to: look), shape: $0.shape) }
      .min { $0.distance < $1.distance }
    guard let nearest, nearest.distance <= farthest else {
      return .arrow
    }
    return nearest.shape
  }
}
