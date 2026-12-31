extension InputMessage {
  private static let space: UInt16 = 49

  /// Whether it may move the shared Mac's focus, or change what the typing after it goes into: a button pressed; a key
  /// pressed with ⌘ or ⌃, or Space with ⌥, on which launchers such as Raycast and Alfred open; a character typed while
  /// those are held; a paste; a system action; or a window, an app or a command opened. One that never arrived leaves
  /// the typing after it with nowhere known to go.
  ///
  /// - Parameter held: The modifiers the viewer holds on the shared Mac as it goes.
  /// - Returns: Whether it may.
  public func mayMoveFocus(holding held: Modifiers) -> Bool {
    switch self {
    case .click(let click): click.down
    case .key(let key): key.down && Self.isShortcut(key.modifiers, onSpace: key.code == Self.space)
    case .text(let typed): Self.isShortcut(held, onSpace: typed.text == " ")
    case .paste, .systemAction, .open: true
    case .frameAck, .pointer, .scroll, .letGo, .draggedOut, .clipboard, .unlock: false
    }
  }

  private static func isShortcut(_ modifiers: Modifiers, onSpace: Bool) -> Bool {
    !modifiers.isDisjoint(with: onSpace ? [.control, .option, .command] : [.control, .command])
  }
}
