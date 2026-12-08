import CoreGraphics
import EchoWire

/// The size of the picture sent: the pixels of the display, or of the part the viewer shows, made smaller only to fit
/// what the viewer shows, never larger.
struct StreamSize: Equatable {
  // A window locked to the display's shape is off it by a pixel or two from rounding; within this, the stream takes
  // the window's own pixels, so one stream pixel is one screen pixel.
  private static let slack = 2

  let width: Int
  let height: Int

  /// Fits a display, or a part of it, into the viewer's picture, keeping its shape, with even sides as the encoder
  /// needs.
  ///
  /// - Parameters:
  ///   - whole: The display's size in pixels.
  ///   - region: The part the viewer shows; none is all of it.
  ///   - viewport: The viewer's picture in pixels; zero sides mean unknown.
  init(display whole: (width: Int, height: Int), region: Region? = nil, viewport: (width: Int, height: Int)) {
    let part = region?.rect(in: CGSize(width: whole.width, height: whole.height))
    let display = part.map { (width: Int($0.width.rounded()), height: Int($0.height.rounded())) } ?? whole
    guard viewport.width > 0, viewport.height > 0, display.width > 0, display.height > 0,
      viewport.width < display.width || viewport.height < display.height
    else {
      width = Self.even(display.width)
      height = Self.even(display.height)
      return
    }
    if viewport.width * display.height <= viewport.height * display.width {
      let fitted = viewport.width * display.height / display.width
      width = Self.even(viewport.width)
      height = Self.even(fitted >= viewport.height - Self.slack ? viewport.height : fitted)
    } else {
      let fitted = viewport.height * display.width / display.height
      height = Self.even(viewport.height)
      width = Self.even(fitted >= viewport.width - Self.slack ? viewport.width : fitted)
    }
  }

  private static func even(_ length: Int) -> Int {
    max(2, length / 2 * 2)
  }
}
