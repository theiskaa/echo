import EchoFront
import EchoWire

nonisolated extension ControlShortcut {
  /// ⌃⌘`, the control shortcut on iOS until the person picks another: the key in Esc's place on a Magic Keyboard for
  /// iPad, which has no Esc, and left of 1 on a full keyboard, so both kinds can type it, in ⌘Esc's corner. ⌘` is
  /// macOS's next window, which the person must be able to send; ⌥` types the grave accent's dead key on many layouts;
  /// ⌃` is many editors' terminal.
  static let mobileStandard = ControlShortcut(keyCode: KeyCode.grave, character: "`", modifiers: [.control, .command])

  /// The shortcuts iOS keeps as it ships, which never reach Echo or never reach it whole: switching apps, Spotlight,
  /// screenshots, Home, quitting, which closes the app's windows, Find and Bold, and ⌘., which arrives as a bare
  /// Escape. The Globe key's own never reach it and carry no modifier Echo can see.
  static let iOSKept: Set<KeyChord> = {
    let kept: [(code: UInt16, modifiers: Modifiers)] = [
      (KeyCode.tab, .command), (KeyCode.tab, [.shift, .command]), (KeyCode.space, .command), (KeyCode.h, .command),
      (KeyCode.q, .command), (KeyCode.f, .command), (KeyCode.b, .command), (KeyCode.period, .command),
    ]
    let screenshots = KeyCode.screenshots.map { (code: $0, modifiers: Modifiers([.shift, .command])) }
    let all = kept + screenshots
    return Set(all.map { KeyChord(keyCode: $0.code, modifiers: $0.modifiers) })
  }()

  /// Why the shortcut can't take control on iOS, or nil when it can: also when it is one of the keys of the menu items
  /// only iOS has.
  var mobileRefusal: Refusal? {
    refusal(kept: Self.iOSKept, ownKeys: MobileMenuKeys.chords)
  }
}
