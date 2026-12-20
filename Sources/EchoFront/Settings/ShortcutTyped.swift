import EchoWire

/// What a key typed while the control shortcut records does, wherever it is recorded.
package enum ShortcutTyped: Equatable, Sendable {
  /// Esc alone: recording stops, the shortcut as it was.
  case stop
  /// A key that types nothing, as a dead key's first press: there is nothing a menu could show, so it waits on.
  case typesNothing
  /// A shortcut that can't take control, and why; it waits on.
  case refused(ControlShortcut, ControlShortcut.Refusal)
  /// A shortcut that can: kept, and recording stops.
  case kept(ControlShortcut)

  /// What a key typed while recording does.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - character: The key's character with no modifier applied, if it types one.
  ///   - modifiers: The modifiers held.
  ///   - kept: The shortcuts the system keeps for itself.
  ///   - ownKeys: The keys of Echo's own menus.
  ///   - ownChords: Echo's own shortcuts told by where their key is.
  /// - Returns: The outcome.
  package static func of(
    keyCode: UInt16,
    character: String?,
    modifiers: Modifiers,
    kept: Set<KeyChord>,
    ownKeys: Set<MenuChord>,
    ownChords: Set<KeyChord> = []
  ) -> ShortcutTyped {
    if keyCode == KeyCode.escape, modifiers.isDisjoint(with: KeyChord.chordModifiers) {
      return .stop
    }
    guard let character, !character.isEmpty else {
      return .typesNothing
    }
    let shortcut = ControlShortcut(keyCode: keyCode, character: character, modifiers: modifiers)
    if let refusal = shortcut.refusal(kept: kept, ownKeys: ownKeys, ownChords: ownChords) {
      return .refused(shortcut, refusal)
    }
    return .kept(shortcut)
  }
}
