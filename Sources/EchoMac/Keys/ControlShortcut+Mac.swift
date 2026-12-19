import EchoFront
import EchoWire

nonisolated extension ControlShortcut {
  /// ⌘Esc, the control shortcut on a Mac until the person picks another.
  static let standard = ControlShortcut(
    keyCode: KeyCode.escape,
    character: KeyCharacters.escape,
    modifiers: .command
  )

  /// The shortcuts macOS keeps on every Mac as it ships, for when the ones it has on can't be read: switching apps and
  /// windows, Spotlight and input sources, Force Quit, locking and logging out, screenshots, the Dock, Mission Control
  /// and Spaces, keyboard access with ⌃ and F1 to F8, mirroring displays, VoiceOver, Help, and the Window menu's Fill
  /// and Center.
  static let macOSFallback: Set<KeyChord> = {
    let kept: [(code: UInt16, modifiers: Modifiers)] = [
      (KeyCode.tab, .command), (KeyCode.tab, [.shift, .command]), (KeyCode.grave, .command),
      (KeyCode.grave, [.shift, .command]), (KeyCode.space, .command), (KeyCode.space, .control),
      (KeyCode.space, [.option, .command]), (KeyCode.space, [.control, .command]),
      (KeyCode.space, [.control, .option]), (KeyCode.escape, [.option, .command]),
      (KeyCode.q, [.control, .command]), (KeyCode.q, [.shift, .command]), (KeyCode.q, [.option, .shift, .command]),
      (KeyCode.d, [.option, .command]), (KeyCode.d, [.control, .command]), (KeyCode.slash, [.shift, .command]),
      (KeyCode.f, [.function, .control]), (KeyCode.c, [.function, .control]), (KeyCode.f1, .command),
      (KeyCode.f5, .command), (KeyCode.f5, [.option, .command]),
    ]
    let screenshots = KeyCode.screenshots.map { (code: $0, modifiers: Modifiers([.shift, .command])) }
    let toClipboard = KeyCode.screenshots.map { (code: $0, modifiers: Modifiers([.control, .shift, .command])) }
    let spaces = KeyCode.arrows.map { (code: $0, modifiers: Modifiers.control) }
    let functionRow = KeyCode.functionKeys.map { (code: $0, modifiers: Modifiers.control) }
    let all = kept + screenshots + toClipboard + spaces + functionRow
    return Set(all.map { KeyChord(keyCode: $0.code, modifiers: $0.modifiers) })
  }()
}
