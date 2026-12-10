import EchoFront
import EchoWire

/// The keyboard on the stage, from whichever view takes the keys: each press it sees comes here, and it does as this
/// says. The modifier keys are followed whenever a view takes the keys, watching too, so as control starts the ones
/// held go down on the Mac, as it never saw them go down. The control shortcut is caught here before anything is sent,
/// watching or controlling: its down takes control or gives it back, and its up is swallowed. While watching every
/// other press goes on to the system, so Echo's own menu keys work. While controlling every press goes to the Mac, as
/// iPadOS left it (``PressRules``), through the remaps (``Remaps``), with the newest key repeating as a Mac's own
/// keyboard repeats it (``KeyRepeat``); only ⌘V goes on to the system, which makes it the paste that reads what was
/// copied here. ⌘'s own times are kept, so the line about ⌘Tab can be told on coming back (``SwitchHint``).
final class StageKeys {
  // ⌘'s last press, for the line about ⌘Tab: when it went down, when it came up or was cancelled, and whether another
  // key went down while it was held.
  private struct Command {
    let down: Duration
    var up: Duration?
    var otherKey = false
  }

  private let shortcut: () -> ControlShortcut
  private let remapsOn: () -> Bool
  private let toggle: () -> Void
  private let clock: any Clock<Duration>
  private let elapsed: () -> Duration
  private var held = ModifierKeys()
  private var repeating = KeyRepeat()
  private var remaps = Remaps(isOn: true)
  // The control shortcut, caught before anything is sent.
  private var shortcutCatch = ShortcutCatch()
  // The keys a menu item took and sent itself, whose own ups, if they come, are swallowed.
  private var taken: Set<UInt16> = []
  // The ⌘V gone on to the system, whose paste sends it.
  private var passedPaste: Key?
  private var command: Command?
  private var resigned: Duration?
  // Sends the repeats of the key held, while one repeats.
  private var repeater: Task<Void, Never>?
  // Where keys go, while controlling.
  private var input: ViewerInput?

  /// Creates the keys, watching.
  ///
  /// - Parameters:
  ///   - shortcut: Reads the control shortcut.
  ///   - remaps: Reads whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
  ///   - clock: What repeats are timed on; the real clock unless a test says otherwise.
  ///   - toggle: Takes control or gives it back, as the control shortcut does.
  init(
    shortcut: @escaping () -> ControlShortcut,
    remaps: @escaping () -> Bool,
    clock: any Clock<Duration> = ContinuousClock(),
    toggle: @escaping () -> Void
  ) {
    self.shortcut = shortcut
    remapsOn = remaps
    self.clock = clock
    elapsed = Self.elapsed(on: clock)
    self.toggle = toggle
  }

  isolated deinit {
    repeater?.cancel()
  }

  /// Whether keys go to the Mac.
  var isControlling: Bool {
    input != nil
  }

  /// The modifiers of the modifier keys held, as their own presses showed them.
  var heldModifiers: Modifiers {
    held.modifiers
  }

  /// Control began: keys go to `input` from now, the modifier keys held going down first.
  ///
  /// - Parameter input: Where they go.
  func start(_ input: ViewerInput) {
    self.input = input
    remaps.isOn = remapsOn()
    // Through the remaps, so a ⌥ held now comes up there after a remap as one pressed later does.
    for key in held.downs.flatMap({ remaps.key($0) }) {
      input.input(.key(key))
    }
  }

  /// Control stopped: no key goes to the Mac, and nothing repeats or stays remapped. The let go that frees what is
  /// held there is the caller's.
  func stop() {
    input = nil
    letGo()
  }

  /// Everything was let go on the Mac: nothing repeats, a remap under way ends there, and a ⌘V gone on to the system
  /// pastes nothing.
  func letGo() {
    repeater?.cancel()
    repeater = nil
    repeating.stop()
    remaps.letGo()
    passedPaste = nil
  }

  /// The view stopped taking the keys, as its window stopped being key or the scene left: which modifier keys are held
  /// is no longer known, as their ups may never come.
  func forgetHeld() {
    held = ModifierKeys()
    shortcutCatch.forget()
    taken = []
  }

  /// A key went down.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether it goes on to the system.
  func began(_ press: StagePress) -> Bool {
    guard let code = HIDKeyCodes.code(press.usage) else {
      return !isControlling
    }
    let flags = ModifierKeys.modifiers(press.flags)
    if ModifierKeys.isModifier(code) {
      let modifiers = held.note(code, down: true, flags: flags)
      noteCommand(code, down: true, at: press.time)
      send(Key(code: code, down: true, modifiers: modifiers))
      return !isControlling
    }
    let modifiers = modifiers(press, flags: flags)
    // A new press of a key a menu item took: that one's up isn't coming.
    taken.remove(code)
    if held.modifiers.contains(.command) {
      command?.otherKey = true
    }
    if shortcutCatch.down(code, modifiers: modifiers, shortcut: shortcut()) == .toggle {
      stopRepeating()
      toggle()
      return false
    }
    guard isControlling else {
      return true
    }
    if PressRules.passesOn(characters: press.characters, modifiers: modifiers, controlling: true) {
      stopRepeating()
      passedPaste = Key(code: code, down: true, modifiers: modifiers)
      return true
    }
    send(Key(code: code, down: true, modifiers: modifiers))
    return false
  }

  /// A key came up, or the system cancelled its press, as when the scene left with it held: its up goes as any up.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether it goes on to the system.
  func ended(_ press: StagePress) -> Bool {
    guard let code = HIDKeyCodes.code(press.usage) else {
      return !isControlling
    }
    let flags = ModifierKeys.modifiers(press.flags)
    if ModifierKeys.isModifier(code) {
      let modifiers = held.note(code, down: false, flags: flags)
      noteCommand(code, down: false, at: press.time)
      send(Key(code: code, down: false, modifiers: modifiers))
      return !isControlling
    }
    let modifiers = modifiers(press, flags: flags)
    if taken.remove(code) != nil || shortcutCatch.up(code, modifiers: modifiers, shortcut: shortcut()) == .swallow {
      return false
    }
    if let pasted = passedPaste, pasted.code == code {
      passedPaste = nil
      send(Key(code: code, down: false, modifiers: modifiers))
      return true
    }
    guard isControlling else {
      return true
    }
    send(Key(code: code, down: false, modifiers: modifiers))
    return false
  }

  /// The menu's Take Control was chosen: whether it takes or gives back control. Chosen by the shortcut's own keys, it
  /// does so once until the key comes up, however often the menu's key repeats.
  ///
  /// - Returns: Whether it toggles.
  func menuToggles() -> Bool {
    shortcutCatch.menu(held: held.modifiers, shortcut: shortcut())
  }

  /// A menu item that sends the Mac a key with ⌘, as Switch Apps sends ⌘Tab and Quit App ⌘Q. Switch Apps' and
  /// Spotlight's own keys, the key with ⌥, take the press before any view sees it, so chosen by that key, ⌥ held and
  /// remapped, the key goes as it would have gone, through the remaps, down and at once up, and its own up, if it
  /// comes, is swallowed. Chosen otherwise, a quick ⌘ press of the key goes.
  ///
  /// - Parameter code: The key.
  func sendCommand(_ code: UInt16) {
    guard let input else {
      return
    }
    stopRepeating()
    let modifiers = held.modifiers
    if remaps.isOn, modifiers.contains(.option), Remaps.remaps(code) {
      taken.insert(code)
      for down in [true, false] {
        let sent =
          Key(code: code, down: down, modifiers: modifiers)
          .map { remaps.key($0) } ?? []
        for key in sent {
          input.input(.key(key))
        }
      }
      return
    }
    let command = modifiers.union(.command)
    let chord = [
      Key(code: ModifierKeys.leftCommand, down: true, modifiers: command),
      Key(code: code, down: true, modifiers: command),
      Key(code: code, down: false, modifiers: command),
      Key(code: ModifierKeys.leftCommand, down: false, modifiers: modifiers),
    ]
    for key in chord.compactMap(\.self) {
      input.input(.key(key))
    }
  }

  /// The paste UIKit made, of a ⌘V or of its own menu's Paste: the V going down with ⌘, to send once what was copied
  /// here is read, and its up where no V seen here will send one. A ⌘V that went on to the system comes up as any key
  /// does. Otherwise the menu's key took the ⌘V before the stage saw it, or the person chose Paste: the up goes at
  /// once, and a V's own up, if it comes, is swallowed.
  ///
  /// - Returns: The keys, while controlling.
  func paste() -> (down: Key, up: Key?)? {
    guard isControlling else {
      return nil
    }
    if let passedPaste {
      return (passedPaste, nil)
    }
    let modifiers = held.modifiers.union(.command)
    guard let down = Key(code: KeyCode.v, down: true, modifiers: modifiers) else {
      return nil
    }
    stopRepeating()
    taken.insert(KeyCode.v)
    return (down, Key(code: KeyCode.v, down: false, modifiers: modifiers))
  }

  /// The scene resigned active, as ⌘Tab, ⌘Space or ⌘H take the person to the iPad's own.
  ///
  /// - Parameter time: When, on the presses' clock.
  func resigned(at time: Duration) {
    resigned = time
  }

  /// The scene is active again: the line to show about how it left, if any (``SwitchHint``). Asked once a leaving.
  ///
  /// - Parameter shown: How many times the line has shown before.
  /// - Returns: The line, or nil for none.
  func switchLine(shown: Int) -> SwitchHint? {
    defer {
      resigned = nil
      command = nil
    }
    guard let resigned, let command else {
      return nil
    }
    let line = SwitchHint.after(
      commandDown: command.down,
      commandUp: command.up,
      resigned: resigned,
      otherKey: command.otherKey,
      shown: shown
    )
    // ⌘'s times against the resign go to the log, so a run on a device can check the window the line is told by.
    let down = String(describing: command.down - resigned)
    let up = command.up.map { String(describing: $0 - resigned) } ?? "held"
    let told = line.map { String(describing: $0) } ?? "none"
    Log.stage.notice(
      "Back after a resign: ⌘ down \(down, privacy: .public), up \(up, privacy: .public), another key \(command.otherKey, privacy: .public), line \(told, privacy: .public)"
    )
    return line
  }

  // The modifiers a key goes with: its own, with ⌘. that iPadOS made an Escape given back its modifiers.
  private func modifiers(_ press: StagePress, flags: Modifiers) -> Modifiers {
    PressRules.modifiers(usage: press.usage, isEscape: press.isEscape, flags: flags, held: held.modifiers)
  }

  // ⌘ going down starts its press, unless the other ⌘ already did; the last ⌘ coming up ends it.
  private func noteCommand(_ code: UInt16, down: Bool, at time: Duration) {
    guard code == ModifierKeys.leftCommand || code == ModifierKeys.rightCommand else {
      return
    }
    if down {
      if command == nil || command?.up != nil {
        command = Command(down: time)
      }
    } else if !held.modifiers.contains(.command) {
      command?.up = time
    }
  }

  // A key goes to the Mac while controlling, through the remaps, and the newest repeats.
  private func send(_ key: Key?) {
    guard let key, let input else {
      return
    }
    for sent in remaps.key(key) {
      input.input(.key(sent))
    }
    repeating.note(key, at: elapsed(), isShortcut: false)
    repeatHeld()
  }

  private func stopRepeating() {
    repeating.stop()
    repeater?.cancel()
    repeater = nil
  }

  // Sends the repeats of the key held, each when it is due, until nothing repeats.
  private func repeatHeld() {
    repeater?.cancel()
    repeater = nil
    guard repeating.next != nil else {
      return
    }
    // Unstructured: sleeps until each repeat is due; cancelled as a new key goes or everything is let go.
    repeater = Task { [weak self, clock] in
      while let wait = self?.untilRepeat() {
        guard (try? await clock.sleep(for: wait)) != nil, !Task.isCancelled else {
          return
        }
        self?.sendRepeat()
      }
    }
  }

  // How long until the next repeat is due, while a key repeats.
  private func untilRepeat() -> Duration? {
    repeating.next.map { $0 - elapsed() }
  }

  // The repeat due now goes, through the remaps, as the key it repeats went.
  private func sendRepeat() {
    guard let key = repeating.fire(at: elapsed()), let input else {
      return
    }
    for sent in remaps.key(key) {
      input.input(.key(sent))
    }
  }

  // The time since now on `clock`.
  private static func elapsed<C: Clock<Duration>>(on clock: C) -> () -> Duration {
    let start = clock.now
    return { start.duration(to: clock.now) }
  }
}
