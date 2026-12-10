import EchoFront
import EchoWire
import SwiftUI

extension KeyboardShortcut {
  /// A menu item's key, as the Mac's menus have it.
  ///
  /// - Parameter chord: The key and its modifiers.
  init(_ chord: MenuChord) {
    self.init(KeyEquivalent(chord.key), modifiers: Self.modifiers(chord.modifiers))
  }

  /// The control shortcut as a menu item's key.
  ///
  /// - Parameter shortcut: The shortcut.
  init(_ shortcut: ControlShortcut) {
    // A shortcut kept always types a character; Esc's is the escape key's own.
    let typed = shortcut.character.first.map { KeyEquivalent($0) } ?? .escape
    self.init(shortcut.keyCode == KeyCode.escape ? .escape : typed, modifiers: Self.modifiers(shortcut.modifiers))
  }

  private static func modifiers(_ modifiers: Modifiers) -> EventModifiers {
    var events: EventModifiers = []
    if modifiers.contains(.command) {
      events.insert(.command)
    }
    if modifiers.contains(.shift) {
      events.insert(.shift)
    }
    if modifiers.contains(.option) {
      events.insert(.option)
    }
    if modifiers.contains(.control) {
      events.insert(.control)
    }
    return events
  }
}
