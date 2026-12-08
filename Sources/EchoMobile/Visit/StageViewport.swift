import CoreGraphics
import EchoFront
import EchoWire

/// What the stage tells the Mac of its size: its pixels on the display shown, once per size, and nothing while the
/// scene is away from the foreground.
struct StageViewport {
  private var report = ViewportReport()
  private var pixels = CGSize.zero
  private var display: UInt32?
  private var foreground = true

  /// A visit begins, or begins again: it knows no display yet, and tells its size afresh.
  mutating func newVisit() {
    report.newVisit()
    display = nil
  }

  /// The stage changed size.
  ///
  /// - Parameter pixels: Its size in pixels.
  /// - Returns: The viewport to tell, if any.
  mutating func resized(_ pixels: CGSize) -> Viewport? {
    self.pixels = pixels
    return next()
  }

  /// The Mac shows `display`, in a new session or the same one.
  ///
  /// - Parameters:
  ///   - display: The display's ID.
  ///   - newSession: Whether a new session began, which knows no size yet.
  /// - Returns: The viewport to tell, if any.
  mutating func shows(_ display: UInt32, newSession: Bool) -> Viewport? {
    if newSession {
      report.newSession()
    }
    self.display = display
    return next()
  }

  /// The picture is asked for again, which tells the same size again.
  ///
  /// - Returns: The viewport to tell, if any.
  mutating func ask() -> Viewport? {
    report.ask()
    return next()
  }

  /// The scene came to the foreground or left it.
  ///
  /// - Parameter foreground: Whether it is in the foreground.
  /// - Returns: The viewport to tell, if any.
  mutating func enter(foreground: Bool) -> Viewport? {
    self.foreground = foreground
    return next()
  }

  private mutating func next() -> Viewport? {
    guard foreground, let display else {
      return nil
    }
    return report.next(Viewport(display: display, width: UInt32(pixels.width), height: UInt32(pixels.height)))
  }
}
