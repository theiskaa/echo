import AppKit
import EchoFront
import EchoWire

/// Which keys the main menu leaves alone now: Zoom In's and Zoom Out's while the person chose Control, as those keys
/// are the other Mac's. They are the keys the items answer now, as the person may have set others for them in System
/// Settings. Read on the main actor wherever AppKit asks from.
final class ZoomKeyHold {
  /// The menu's Zoom In and Zoom Out items, their hidden twin included.
  var items: [NSMenuItem] = []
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
    guard let characters, !characters.isEmpty, items.contains(where: { Self.answers($0, characters, modifiers) }) else {
      return false
    }
    return viewer()?.controlling == true
  }

  // Whether `item` answers a key: by the character it types, Shift or not, as the menu matches it, and the other
  // modifiers its key goes with; the person's own key for it in place of the one it was made with.
  private static func answers(_ item: NSMenuItem, _ characters: String, _ modifiers: Modifiers) -> Bool {
    let key = item.userKeyEquivalent.isEmpty ? item.keyEquivalent : item.userKeyEquivalent
    let mask = Modifiers(item.keyEquivalentModifierMask)
    return !key.isEmpty && key.lowercased() == characters.lowercased()
      && mask.subtracting(.shift) == modifiers.subtracting(.shift)
  }
}
