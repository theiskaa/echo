import CoreGraphics

/// What of the Mac's display shows on the stage: the part, as shares of the display's width and height from its top
/// left, kept on the display, read from where the picture has scrolled to; and back, where it scrolls to for a part
/// to show about a middle. Pure.
package struct ShownPart: Equatable {
  /// The part, as shares of the display.
  package let rect: CGRect

  /// What shows of a picture scrolled to `offset` in `room`.
  ///
  /// - Parameters:
  ///   - offset: The top left of what shows, in the picture's points from its own top left; less than zero where the
  ///     picture stands in from the room's edge.
  ///   - room: What the stage shows of it, uncovered, in points.
  ///   - picture: The picture's size, in points.
  package init(offset: CGPoint, room: CGSize, picture: CGSize) {
    guard picture.width > 0, picture.height > 0 else {
      rect = CGRect(x: 0, y: 0, width: 1, height: 1)
      return
    }
    let shown = CGRect(origin: offset, size: room)
      .intersection(CGRect(origin: .zero, size: picture))
    rect =
      shown.isNull
      ? CGRect(x: 0, y: 0, width: 1, height: 1)
      : CGRect(
        x: shown.minX / picture.width,
        y: shown.minY / picture.height,
        width: shown.width / picture.width,
        height: shown.height / picture.height
      )
  }

  /// Whether it is all of the display, but for what rounding leaves.
  package var isWhole: Bool {
    min(rect.width, rect.height) > Self.nearlyWhole
  }

  // Not measured: less than a point of the map's.
  private static let nearlyWhole = 0.99

  /// Its middle, as shares of the display.
  package var middle: CGPoint {
    CGPoint(x: rect.midX, y: rect.midY)
  }

  /// Where a picture scrolls to show `middle` in the middle of `room`, before it is kept in the room.
  ///
  /// - Parameters:
  ///   - middle: The middle, as shares of the display.
  ///   - room: What the stage shows of it, uncovered, in points.
  ///   - picture: The picture's size, in points.
  /// - Returns: The top left of what shows, in the picture's points.
  package static func offset(middle: CGPoint, room: CGSize, picture: CGSize) -> CGPoint {
    CGPoint(x: middle.x * picture.width - room.width / 2, y: middle.y * picture.height - room.height / 2)
  }
}
