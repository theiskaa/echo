import EchoFront
import EchoUI

/// What a hardware key writes, for what is typed over a paused picture, or just before it, to be kept as the on-screen
/// keyboard's is. Any other key writes nothing and is only the Mac's: one with ⌘ or ⌃, ⌥Space, which opens Spotlight or
/// a launcher there, the control shortcut, an arrow, Esc, the keypad's Enter, and Return, Tab or Delete with ⇧ or ⌥,
/// which an app takes as another key. In a password field to clear first, as a pause cut the password short, that Enter
/// and those Returns are a Return too, as each would submit it. Pure.
nonisolated enum WrittenPress: Equatable {
  /// Its own characters, a Return pressed alone as a line break and a Tab as a tab.
  case text(String)
  /// Delete pressed alone, which takes back what is before it.
  case delete

  /// What the on-screen keyboard would send for it.
  var sent: [TypingBuffer.Sent] {
    switch self {
    case .text(let text): text.map { .typed($0) }
    case .delete: [.delete]
    }
  }

  /// What a key of the keys row writes; nil for nothing.
  init?(_ key: KeyRowKey) {
    switch key {
    case .returnKey: self = .text("\n")
    case .tab: self = .text("\t")
    case .space: self = .text(" ")
    case .delete: self = .delete
    default: return nil
    }
  }

  /// What a key press writes; nil for nothing.
  ///
  /// - Parameters:
  ///   - press: The key press.
  ///   - shortcut: The control shortcut.
  ///   - passwordCut: Whether the Mac's field is a password field to clear first; not unless said.
  init?(_ press: KeyPress, shortcut: ControlShortcut, passwordCut: Bool = false) {
    let modifiers = ModifierKeys.modifiers(press.flags)
    guard let code = HIDKeyCodes.code(press.usage), !shortcut.matches(code, modifiers),
      modifiers.isDisjoint(with: [.command, .control]), !SwitcherRemap.remaps(code, with: modifiers)
    else {
      return nil
    }
    let alone = modifiers.isDisjoint(with: .chord)
    switch code {
    case KeyCode.returnKey where alone || passwordCut, KeyCode.enter where passwordCut: self = .text("\n")
    case KeyCode.tab where alone: self = .text("\t")
    case KeyCode.delete where alone: self = .delete
    default:
      let typed = press.typed
      guard !typed.isEmpty, !MobileKeyCharacters.isName(typed), TextSending.problem(typed) == nil else {
        return nil
      }
      self = .text(typed)
    }
  }
}
