import EchoFront
import EchoUI
import EchoWire

/// Keys Settings answers itself, as System Settings does: ⌘1 to ⌘N turn to the sections in the sidebar's order and ⌘[
/// and ⌘] go back and forward, even while a field takes the keys; ↑ and ↓ alone turn to the section before or after,
/// as the sidebar's list did, while none does.
enum SettingsKeys {
  /// What a key does in Settings.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - characters: The key's characters with no modifier applied, if it types any.
  ///   - modifiers: The modifiers held.
  ///   - typing: Whether a field takes the keys.
  ///   - recording: Whether the control shortcut is being recorded, which takes every key.
  ///   - section: The section shown.
  /// - Returns: The section to turn to, or back or forward; nil when the key goes on to the content and the menus.
  static func event(
    keyCode: UInt16,
    characters: String?,
    modifiers: Modifiers,
    typing: Bool,
    recording: Bool,
    from section: SettingsSection
  ) -> SettingsEvent? {
    guard !recording else {
      return nil
    }
    let held = modifiers.intersection(.chord)
    guard held.isEmpty else {
      return chord(characters, held)
    }
    return typing ? nil : arrow(keyCode, from: section)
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

  // ↑ or ↓: the section before or after, staying at either end.
  private static func arrow(_ keyCode: UInt16, from section: SettingsSection) -> SettingsEvent? {
    let all = SettingsPresenter.sections
    guard let index = all.firstIndex(of: section) else {
      return nil
    }
    switch keyCode {
    case KeyCode.up: return .choose(all[max(index - 1, all.startIndex)])
    case KeyCode.down: return .choose(all[min(index + 1, all.endIndex - 1)])
    default: return nil
    }
  }
}
