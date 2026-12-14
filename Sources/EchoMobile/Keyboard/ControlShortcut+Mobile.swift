import EchoFront
import EchoWire

nonisolated extension ControlShortcut {
  /// ⌘/, the control shortcut on iOS until the person picks another, as the person chose: one hand types it on any
  /// keyboard, a Magic Keyboard for iPad included, and iPadOS hands it to Echo. While controlling it takes and gives
  /// back control instead of reaching the Mac, where code editors comment a line with it and Finder and Safari show
  /// their status bar; ⌃⌘` stays an ordinary choice.
  static let standard = ControlShortcut(keyCode: KeyCode.slash, character: "/", modifiers: .command)

  /// The shortcuts iOS keeps as it ships, which never reach Echo or never reach it whole: switching apps, Spotlight,
  /// screenshots, Home, quitting, which closes the app's windows, Find and Bold, and ⌘., which arrives as a bare
  /// Escape; and ⌃⌘Q, which may lock the iPad and locks the Mac, and ⇧⌘Q and ⌥⇧⌘Q, which log the Mac out, so none is
  /// ever a slipped modifier away from the shortcut. The Globe key's own never reach it and carry no modifier Echo can
  /// see.
  static let iOSKept: Set<KeyChord> = {
    let kept: [(code: UInt16, modifiers: Modifiers)] = [
      (KeyCode.tab, .command), (KeyCode.tab, [.shift, .command]), (KeyCode.space, .command), (KeyCode.h, .command),
      (KeyCode.q, .command), (KeyCode.f, .command), (KeyCode.b, .command), (KeyCode.period, .command),
      (KeyCode.q, [.control, .command]), (KeyCode.q, [.shift, .command]), (KeyCode.q, [.option, .shift, .command]),
    ]
    let screenshots = KeyCode.screenshots.map { (code: $0, modifiers: Modifiers([.shift, .command])) }
    let all = kept + screenshots
    return Set(all.map { KeyChord(keyCode: $0.code, modifiers: $0.modifiers) })
  }()

  /// Why the shortcut can't take control on iOS, or nil when it can: also when it is one of the keys of the menu items
  /// only iOS has.
  var refusal: Refusal? {
    refusal(kept: Self.iOSKept, ownKeys: MobileMenuKeys.chords)
  }
}
