import CoreGraphics
import EchoFront

/// Where the picture goes for a window to fill it: as large as all of the window shows in the room the picture has
/// there, and no larger than fingers zoom it; Fit, where the window is about as large as its display. Pure.
nonisolated enum WindowZoom {
  // How many times the zoom is worked out again for the room it leaves: under a trackpad, less zoom leaves less room.
  // Each only takes some off, and past the third the room no longer changes by a point.
  private static let rounds = 4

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
    let size = CGSize(width: window.width * display.width, height: window.height * display.height)
    guard size.width > 0, size.height > 0 else {
      return .fit
    }
    var zoom = PictureZoom.top(fit: fit)
    for _ in 0..<rounds {
      guard zoom > fit, let room = room(zoom) else {
        return .fit
      }
      zoom = min(zoom, room.width / size.width, room.height / size.height)
    }
    return PictureZoom(zoom, fit: fit)
  }
}
