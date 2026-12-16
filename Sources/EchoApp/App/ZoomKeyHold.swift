import EchoFront
import EchoWire

/// Which keys the main menu leaves alone now: Zoom In's and Zoom Out's while the person chose Control, as those keys
/// are the other Mac's. Read on the main actor wherever AppKit asks from.
final class ZoomKeyHold {
  private let viewer: () -> ViewerMenuState?

  /// Creates the hold.
  ///
  /// - Parameter viewer: What the View menu shows of the visit on the main window's card; nil without one.
  init(viewer: @escaping () -> ViewerMenuState?) {
    self.viewer = viewer
  }

  /// Whether the menu leaves a key alone now.
  ///
  /// - Parameters:
  ///   - characters: The key's characters with no modifier but Shift applied, if it types any.
  ///   - modifiers: The modifiers it goes with.
  /// - Returns: Whether it does.
  func holds(_ characters: String?, _ modifiers: Modifiers) -> Bool {
    viewer()?.controlling == true && MenuKeys.zooms(characters, modifiers)
  }
}
