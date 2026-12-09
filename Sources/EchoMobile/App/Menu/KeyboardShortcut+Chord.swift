import EchoFront
import SwiftUI

extension KeyboardShortcut {
  /// A menu item's key, as the Mac's menus have it.
  ///
  /// - Parameter chord: The key and its modifiers.
  init(_ chord: MenuChord) {
    var modifiers: EventModifiers = []
    if chord.modifiers.contains(.command) {
      modifiers.insert(.command)
    }
    if chord.modifiers.contains(.shift) {
      modifiers.insert(.shift)
    }
    if chord.modifiers.contains(.option) {
      modifiers.insert(.option)
    }
    if chord.modifiers.contains(.control) {
      modifiers.insert(.control)
    }
    self.init(KeyEquivalent(chord.key), modifiers: modifiers)
  }
}
