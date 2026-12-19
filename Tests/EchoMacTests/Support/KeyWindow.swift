import AppKit

/// A window that says it is key and on the Space on screen until a test says otherwise.
final class KeyWindow: NSWindow {
  /// Whether it says it is key.
  var key = true
  /// Whether it says it is on the Space on screen.
  var onSpace = true

  override var isKeyWindow: Bool {
    key
  }

  override var isOnActiveSpace: Bool {
    onSpace
  }
}
