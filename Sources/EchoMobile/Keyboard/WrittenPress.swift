import EchoFront
import EchoUI
import EchoWire

/// What a key of a hardware keyboard or the keys row writes, for it to be typing as the on-screen keyboard's is where
/// that stays here (``StageInput/writesHere(_:)``): every key that writes, deletes or submits on the Mac, a Return
/// however pressed as a line break, a Delete as one Delete, ⌦ and a dead key as nothing. Any other is only the Mac's:
/// one with ⌘ or ⌃, ⌥Space, which opens Spotlight or a launcher there, the control shortcut, a Tab with a modifier, an
/// arrow, Esc. Pure.
nonisolated struct WrittenPress: Equatable {
  /// What a key can write.
  enum Writing: Equatable {
    /// Its characters, a Return as a line break and a Tab as a tab.
    case text(String)
    /// A Delete, which takes back what is before it.
    case delete
    /// Nothing here, whatever it does on the Mac.
    case nothing
  }

  /// What it writes.
  let writing: Writing
  /// Whether the Mac's apps take the key as just that, as they don't ⇧Return: what waits over a pause goes as plain
  /// keys.
  let isPlain: Bool

  /// Whether it writes a tab.
  var isTab: Bool {
    writing == .text("\t")
  }

  /// What the on-screen keyboard would send for it.
  var sent: [TypingBuffer.Sent] {
    switch writing {
    case .text(let text): text.map { .typed($0) }
    case .delete: [.delete]
    case .nothing: []
    }
  }

  private init(_ writing: Writing, isPlain: Bool = true) {
    self.writing = writing
    self.isPlain = isPlain
  }

  /// What a key press writes; nil for one that is only the Mac's.
  ///
  /// - Parameters:
  ///   - press: The key press.
  ///   - shortcut: The control shortcut.
  init?(_ press: KeyPress, shortcut: ControlShortcut) {
    let modifiers = ModifierKeys.modifiers(press.flags)
    guard let code = HIDKeyCodes.code(press.usage), !KeyCode.isModifier(code), !shortcut.matches(code, modifiers),
      modifiers.isDisjoint(with: [.command, .control]), !SwitcherRemap.remaps(code, with: modifiers)
    else {
      return nil
    }
    let alone = modifiers.isDisjoint(with: .chord)
    switch code {
    case KeyCode.returnKey, KeyCode.enter: self.init(.text("\n"), isPlain: alone && code == KeyCode.returnKey)
    case KeyCode.tab where alone: self.init(.text("\t"))
    case KeyCode.delete: self.init(.delete, isPlain: alone)
    case KeyCode.forwardDelete: self.init(.nothing, isPlain: false)
    default:
      let typed = press.typed
      guard !MobileKeyCharacters.isName(typed), TextSending.problem(typed) == nil else {
        return nil
      }
      // A key that types nothing by itself is a dead key, whose accent waits for the next letter.
      self.init(typed.isEmpty ? .nothing : .text(typed), isPlain: !typed.isEmpty)
    }
  }

  /// What a key of the keys row writes, one of the person's own shortcuts as its keys; nil for one that is only the
  /// Mac's or the row's.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - shortcuts: The person's shortcuts.
  init?(_ key: KeyRowKey, shortcuts: [RowShortcut]) {
    var (key, modifiers) = (key, Modifiers())
    if case .shortcut(let id) = key, let shortcut = shortcuts.first(where: { $0.id == id }) {
      (key, modifiers) = (shortcut.key, shortcut.modifiers)
    }
    guard modifiers.isDisjoint(with: [.command, .control]) else {
      return nil
    }
    let alone = modifiers.isEmpty
    switch key {
    case .returnKey: self.init(.text("\n"), isPlain: alone)
    case .tab where alone: self.init(.text("\t"))
    case .space where !modifiers.contains(.option): self.init(.text(" "))
    case .delete: self.init(.delete, isPlain: alone)
    case .character(let character) where alone: self.init(.text(String(character)))
    // What a character is with a modifier only the Mac's keyboard layout says.
    case .character, .forwardDelete: self.init(.nothing, isPlain: false)
    default: return nil
    }
  }
}
