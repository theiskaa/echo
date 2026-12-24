import AppKit
import EchoWire

/// The main menu, which lets Zoom In and Zoom Out answer their keys only while the person hasn't chosen Control: then
/// those keys are the other Mac's, from whichever window is key, Settings too, and only a click on the items zooms the
/// picture here (``ZoomKeyHold``).
nonisolated final class MainMenuBar: NSMenu {
  private let hold: ZoomKeyHold?
  /// Whether the key being answered is one held down, repeating.
  private(set) var isRepeat = false

  /// Creates the main menu.
  ///
  /// - Parameter hold: Which keys it leaves alone now.
  @MainActor
  init(hold: ZoomKeyHold) {
    self.hold = hold
    super.init(title: "")
  }

  // Echo builds its menus in code; one read from a file leaves no key alone.
  required init(coder: NSCoder) {
    hold = nil
    super.init(coder: coder)
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    let hold = hold
    let characters = event.charactersIgnoringModifiers
    let modifiers = Modifiers(event.modifierFlags)
    // AppKit sends keys to the menus on the main thread.
    let held = MainActor.assumeIsolated {
      hold?.holds(characters, modifiers) == true
    }
    isRepeat = event.isARepeat
    defer { isRepeat = false }
    return held ? false : super.performKeyEquivalent(with: event)
  }
}
