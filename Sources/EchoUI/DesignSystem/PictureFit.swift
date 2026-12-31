import SwiftUI

/// Where the picture stands at Fit: in the display's shape, as large as fits its room, centred, so the viewport has
/// the display's shape and the stream has one pixel for each pixel on the screen, with no bars drawn into it. Asked
/// to, it stands at the room's top instead, so what comes or goes under it never moves it while it still fits.
public enum PictureFit {
  /// The picture's frame in its room.
  ///
  /// - Parameters:
  ///   - display: The display's size, in any unit: only its shape counts.
  ///   - room: The room the picture has.
  ///   - top: Whether it stands at the room's top rather than in its middle, where the room is taller than it needs.
  /// - Returns: The frame, in whole points; the whole room before the display's shape is known.
  public static func frame(display: CGSize, in room: CGSize, top: Bool = false) -> CGRect {
    guard display.width > 0, display.height > 0, room.width > 0, room.height > 0 else {
      return CGRect(origin: .zero, size: room)
    }
    let scale = min(room.width / display.width, room.height / display.height)
    let width = round(display.width * scale)
    let height = round(display.height * scale)
    return CGRect(
      x: round((room.width - width) / 2),
      y: top ? .zero : round((room.height - height) / 2),
      width: width,
      height: height
    )
  }

  /// The least frame in the display's shape that covers all of its room, as in full screen: it reaches past the room's
  /// sides, or its top and foot, by as much either way.
  ///
  /// - Parameters:
  ///   - display: The display's size, in any unit: only its shape counts.
  ///   - room: The room the picture covers.
  /// - Returns: The frame, never rounded, as one a point short would leave a line of the room bare; the whole room
  ///   before the display's shape is known.
  public static func cover(display: CGSize, in room: CGSize) -> CGRect {
    guard display.width > 0, display.height > 0, room.width > 0, room.height > 0 else {
      return CGRect(origin: .zero, size: room)
    }
    let scale = max(room.width / display.width, room.height / display.height)
    let size = CGSize(width: display.width * scale, height: display.height * scale)
    return CGRect(
      x: (room.width - size.width) / 2,
      y: (room.height - size.height) / 2,
      width: size.width,
      height: size.height
    )
  }
}
