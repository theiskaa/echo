import AppKit

/// The command palette's window: clear and borderless, laid over the main window as its child, so it moves with it and
/// stays in front of it. It takes the keys while the palette is open, so the main window isn't key and nothing typed
/// reaches the other Mac, and every click over the main window, so one beside the panel closes it rather than landing
/// under it.
final class PaletteWindow: NSPanel {
  /// Told as the window stops having the keys, as when another of Echo's windows takes them.
  var resigned: () -> Void = {}

  /// Creates the window, unseen.
  ///
  /// - Parameter content: What it shows, filling it.
  init(content: NSView) {
    super.init(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
    isOpaque = false
    backgroundColor = .clear
    // The panel draws its own shadow; the window's would outline the whole clear window.
    hasShadow = false
    // Said outright: a clear window left to choose lets a click where nothing is drawn through to the window under it.
    ignoresMouseEvents = false
    hidesOnDeactivate = false
    collectionBehavior = [.transient, .ignoresCycle, .fullScreenAuxiliary]
    isReleasedWhenClosed = false
    contentView = content
  }

  override var canBecomeKey: Bool {
    true
  }

  override var canBecomeMain: Bool {
    false
  }

  override func resignKey() {
    super.resignKey()
    resigned()
  }
}
