import CoreGraphics
import EchoUI

/// The map of the Mac's display in the corner of what shows of its picture while zoomed past Fit: the display's
/// outline in its shape, with the part that shows outlined in it. It stays while zoomed, and goes at Fit and while
/// Echo's keyboard is up, as the typing zoom follows the caret. A tap on it goes back to Fit; a drag in it moves the
/// view to have the point under the finger in its middle. Pure.
nonisolated enum ZoomMap {
  // The display's middle, as shares of it.
  private static let middle = CGPoint(x: 0.5, y: 0.5)

  /// Whether the map shows.
  ///
  /// - Parameters:
  ///   - zoomed: Whether the zoom is past Fit.
  ///   - typing: Whether Echo's keyboard is up.
  /// - Returns: Whether it shows.
  static func shows(zoomed: Bool, typing: Bool) -> Bool {
    zoomed && !typing
  }

  /// The map's size: the display's shape, as large as fits ``ZoomHintLook/map``.
  ///
  /// - Parameter display: The display's size.
  /// - Returns: The map's size; none for a display of no size.
  static func size(_ display: CGSize) -> CGSize {
    guard display.width > 0, display.height > 0 else {
      return .zero
    }
    let room = ZoomHintLook.map
    let scale = min(room.width / display.width, room.height / display.height)
    return CGSize(width: display.width * scale, height: display.height * scale)
  }

  /// The part that shows, in the map.
  ///
  /// - Parameters:
  ///   - shown: What of the display shows, as shares of it.
  ///   - map: The map's size.
  /// - Returns: Its frame in the map; none where nothing of the display shows.
  static func part(_ shown: CGRect, in map: CGSize) -> CGRect {
    let whole = CGRect(x: 0, y: 0, width: 1, height: 1)
    let part = shown.intersection(whole)
    guard !part.isNull else {
      return .zero
    }
    return CGRect(
      x: part.minX * map.width,
      y: part.minY * map.height,
      width: part.width * map.width,
      height: part.height * map.height
    )
  }

  /// The place of the display a point of the map stands for, kept on the display.
  ///
  /// - Parameters:
  ///   - point: The point, in the map's points.
  ///   - map: The map's size.
  /// - Returns: The place, as shares of the display across and down; the middle for a map of no size.
  static func place(_ point: CGPoint, in map: CGSize) -> CGPoint {
    guard map.width > 0, map.height > 0 else {
      return middle
    }
    return CGPoint(x: min(max(point.x / map.width, 0), 1), y: min(max(point.y / map.height, 0), 1))
  }
}
