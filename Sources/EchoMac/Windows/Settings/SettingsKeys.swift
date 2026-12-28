import EchoFront
import EchoUI
import EchoWire

/// Keys Settings answers itself: ⌘1 to ⌘N turn to the sections in the sidebar's order, this Mac first, and ⌘[ and ⌘]
/// go back and forward; ↑ and ↓ alone turn to the section above or below the one shown, unless a control of the page
/// has the keys, as one reached with Tab while macOS's Keyboard Navigation is on: then they are that control's.
enum SettingsKeys {
  /// What a key does in Settings.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - characters: The key's characters with no modifier applied, if it types any.
  ///   - modifiers: The modifiers held.
  ///   - shown: The section shown.
  ///   - recording: Whether the control shortcut is being recorded, which takes every key.
  ///   - pageHasKeys: Whether a control of the page has the keys, which takes the arrows.
  /// - Returns: The section to turn to, or Back or Forward; nil when the key goes on to the content and the menus.
  static func event(
    keyCode: UInt16,
    characters: String?,
    modifiers: Modifiers,
    shown: SettingsSection,
    recording: Bool,
    pageHasKeys: Bool
  ) -> SettingsEvent? {
    guard !recording else {
      return nil
    }
    let held = modifiers.intersection(.chord)
    guard held.isEmpty else {
      return chord(characters, held)
    }
    return pageHasKeys ? nil : beside(shown, keyCode)
  }

  // ⌘1 to ⌘N, ⌘[ and ⌘], by the character the key types, as the View menu's items match them.
  private static func chord(_ characters: String?, _ held: Modifiers) -> SettingsEvent? {
    guard let characters, characters.count == 1, let key = characters.first else {
      return nil
    }
    let chord = MenuChord(key, held)
    switch chord {
    case MenuKeys.settingsBack: return .back
    case MenuKeys.settingsForward: return .forward
    default:
      return MenuKeys.settingsSections.firstIndex(of: chord)
        .map { .choose(SettingsPresenter.sections[$0]) }
    }
  }

  // ↑ or ↓: the section above or below the one shown, staying at either end.
  private static func beside(_ shown: SettingsSection, _ keyCode: UInt16) -> SettingsEvent? {
    let sections = SettingsPresenter.sections
    guard let place = sections.firstIndex(of: shown) else {
      return nil
    }
    return switch keyCode {
    case KeyCode.up: .choose(sections[max(place - 1, sections.startIndex)])
    case KeyCode.down: .choose(sections[min(place + 1, sections.endIndex - 1)])
    default: nil
    }
  }
}
