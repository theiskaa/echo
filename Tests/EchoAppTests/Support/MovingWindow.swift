import AppKit

/// A window that says it is on the screen until a test says otherwise, never shown, that counts the frames it is given
/// and keeps each as given: AppKit doesn't pull it inside the screen's visible part, as it would a titled window it
/// thinks is on the screen, so a test's frames hold whatever displays the Mac has.
final class MovingWindow: NSWindow {
  /// Whether it says it is on the screen.
  var shown = true
  /// How many frames it has been given.
  private(set) var framesSet = 0

  override var isVisible: Bool {
    shown
  }

  /// A window at 200, 200, 900 by 600.
  convenience init() {
    self.init(
      contentRect: NSRect(x: 200, y: 200, width: 900, height: 600),
      styleMask: [.titled, .resizable],
      backing: .buffered,
      defer: false
    )
    isReleasedWhenClosed = false
  }

  /// Takes `frameRect` as it is, on any screen.
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }

  override func setFrame(_ frameRect: NSRect, display flag: Bool) {
    framesSet += 1
    super.setFrame(frameRect, display: flag)
  }
}
