import CoreGraphics
import EchoFront

/// Where the picture goes for a window of the Mac's: as large as all of the window shows in the room the picture has
/// there, and no larger than ``most``; Fit, where the window is about as large as its display. Pure.
nonisolated enum WindowZoom {
  // How many times the zoom is worked out again for the room it leaves: under a trackpad, less zoom leaves less room.
  // Each only takes some off, and past the third the room no longer changes by a point.
  private static let rounds = 4
  // The most a window shows at: the Mac's 13-point text at about 10, which reads without being blown up. Not measured:
  // 100% was too near on an open Duo.
  private static let most: CGFloat = 0.75
  // The least all of a display shows at and still reads, so the picture needs no zoom for a window: the Mac's 13-point
  // text at about 8. Not measured: an iPad shows all of a 1920-point display at 0.71.
  private static let readable: CGFloat = 0.65
  // The least of its display a window takes each way to be in sight there. Not measured: some 40 points of a 1920-point
  // display, far more than the point a window manager leaves of those it parks at the display's corner.
  private static let sliver: CGFloat = 0.02

  /// Whether a window is in sight on its display, and not only the sliver of one parked out of the way.
  ///
  /// - Parameter window: The window's place on its display, as shares of it.
  /// - Returns: Whether it is.
  static func isInSight(_ window: CGRect) -> Bool {
    window.width >= sliver && window.height >= sliver
  }

  /// Whether all of a display would show in the picture's room large enough to read.
  ///
  /// - Parameters:
  ///   - display: The display's size, in the Mac's points.
  ///   - room: What of the picture shows at a zoom past Fit, in screen points; nil where that isn't known.
  /// - Returns: Whether it would.
  static func reads(_ display: CGSize, room: (CGFloat) -> CGSize?) -> Bool {
    whole(display, room: room)
      .map { $0 >= readable } ?? false
  }

  /// Works it out.
  ///
  /// - Parameters:
  ///   - window: The window's place on its display, as shares of it.
  ///   - display: The display's size, in the Mac's points.
  ///   - fit: The room's Fit, as a size.
  ///   - room: What of the picture shows at a zoom past Fit, in screen points; nil where that isn't known.
  /// - Returns: The zoom.
  static func onto(
    _ window: CGRect,
    of display: CGSize,
    fit: CGFloat,
    room: (CGFloat) -> CGSize?
  ) -> PictureZoom {
    whole(CGSize(width: window.width * display.width, height: window.height * display.height), room: room)
      .map { PictureZoom.landing($0, fit: fit) } ?? .fit
  }

  // The most all of a size, in the Mac's points, shows at, up to ``most``.
  private static func whole(_ size: CGSize, room: (CGFloat) -> CGSize?) -> CGFloat? {
    guard size.width > 0, size.height > 0 else {
      return nil
    }
    var zoom = most
    for _ in 0..<rounds {
      guard let room = room(zoom) else {
        return nil
      }
      zoom = min(zoom, room.width / size.width, room.height / size.height)
    }
    return zoom
  }

  /// Where a window is in what shows once the picture went to it: its middle in the middle of that, as far as the
  /// display's edges let it.
  ///
  /// - Parameters:
  ///   - window: The window's place on its display, as shares of it.
  ///   - picture: How large all of the display is drawn at that zoom, in screen points.
  ///   - shown: What of it shows there, in screen points.
  /// - Returns: Where, from the top left of what shows.
  static func lands(_ window: CGRect, picture: CGSize, shown: CGSize) -> CGRect {
    func start(_ middle: CGFloat, _ whole: CGFloat, _ part: CGFloat) -> CGFloat {
      whole > part ? min(max(middle * whole - part / 2, 0), whole - part) : (whole - part) / 2
    }
    return CGRect(
      x: window.minX * picture.width - start(window.midX, picture.width, shown.width),
      y: window.minY * picture.height - start(window.midY, picture.height, shown.height),
      width: window.width * picture.width,
      height: window.height * picture.height
    )
  }
}
