extension InputMessage {
  /// Whether it may move the shared Mac's focus, or change what the typing after it goes into: a button pressed, a key
  /// pressed with ⌘ or ⌃, a character typed while either is held, a paste or a system action. One that never arrived
  /// leaves the typing after it with nowhere known to go.
  ///
  /// - Parameter held: The modifiers the viewer holds on the shared Mac as it goes.
  /// - Returns: Whether it may.
  public func mayMoveFocus(holding held: Modifiers) -> Bool {
    let shortcut: Modifiers = [.control, .command]
    return switch self {
    case .click(let click): click.down
    case .key(let key): key.down && !key.modifiers.isDisjoint(with: shortcut)
    case .text: !held.isDisjoint(with: shortcut)
    case .paste, .systemAction: true
    case .frameAck, .pointer, .scroll, .letGo, .draggedOut, .clipboard, .unlock: false
    }
  }
}
