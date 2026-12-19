import CoreGraphics

/// What the capture lists now, as the picture reads it: this Mac's displays, main first, and those of Echo's windows
/// asked for that it found, which a stream made from it leaves out.
struct Listing {
  /// One display.
  struct Display {
    /// Its ID.
    let id: UInt32
    /// Its size in points, which a part of it is placed in, read as it is asked; zero where it isn't read.
    var points: () -> CGSize = { .zero }
    /// Its size in pixels, read as it is asked: a display's resolution may change while a stream of it runs.
    let pixels: () -> (width: Int, height: Int)
  }

  /// The displays, main first.
  let displays: [Display]
  /// The windows found among those asked for.
  let hidden: Set<CGWindowID>
  /// ScreenCaptureKit's own listing these were read from, which only the live stream uses; empty in tests.
  let screen: Screen

  /// The display with this ID, or the main one where none has it.
  ///
  /// - Parameter id: A display's ID from the viewer.
  /// - Returns: The display; nil only when none is listed, as while the display sleeps.
  func display(_ id: UInt32) -> Display? {
    Screen.pick(id, from: displays) { $0.id }
  }
}
