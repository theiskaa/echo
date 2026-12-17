import EchoFront
import EchoUI
import EchoWire

/// Keys Settings answers itself: ⌘1 to ⌘N turn to the sections in the sidebar's order and ⌘[ and ⌘] to the section
/// above or below the one shown, even while a field takes the keys; ↑ and ↓ alone do as ⌘[ and ⌘], as the sidebar's
/// list did, while none does.
enum SettingsKeys {
  /// What a key does in Settings.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - characters: The key's characters with no modifier applied, if it types any.
  ///   - modifiers: The modifiers held.
  ///   - typing: Whether a field takes the keys.
  ///   - recording: Whether the control shortcut is being recorded, which takes every key.
  /// - Returns: The section to turn to, or the previous or next one; nil when the key goes on to the content and the
  ///   menus.
  static func event(
    keyCode: UInt16,
    characters: String?,
    modifiers: Modifiers,
    typing: Bool,
    recording: Bool
  ) -> SettingsEvent? {
    guard !recording else {
      return nil
    }
    let held = modifiers.intersection(.chord)
    guard held.isEmpty else {
      return chord(characters, held)
    }
    return typing ? nil : arrow(keyCode)
  }

  // ⌘1 to ⌘N, ⌘[ and ⌘], by the character the key types, as the View menu's items match them.
  private static func chord(_ characters: String?, _ held: Modifiers) -> SettingsEvent? {
    guard let characters, characters.count == 1, let key = characters.first else {
      return nil
    }
    let chord = MenuChord(key, held)
    switch chord {
    case MenuKeys.settingsPrevious: return .previous
    case MenuKeys.settingsNext: return .next
    default:
      return MenuKeys.settingsSections.firstIndex(of: chord)
        .map { .choose(SettingsPresenter.sections[$0]) }
    }
  }

  // ↑ or ↓: the section above or below, staying at either end.
  private static func arrow(_ keyCode: UInt16) -> SettingsEvent? {
    switch keyCode {
    case KeyCode.up: .previous
    case KeyCode.down: .next
    default: nil
    }
  }
}
