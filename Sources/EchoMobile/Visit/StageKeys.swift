import EchoFront
import EchoUI
import EchoWire

/// The keyboard on the stage, from whichever view takes the keys: each press it sees comes here, and it says what the
/// press did. The modifier keys are followed whenever a view takes the keys, watching too, so as control starts the
/// ones held go down on the Mac, as it never saw them go down. The control shortcut is caught here before anything is
/// sent, watching or controlling (``ShortcutCatch``). While watching every other press goes on to the system, so Echo's
/// own menu keys work. While controlling every press goes to the Mac as the Mac has it (``PressReader``), through the
/// remaps (``Remaps``), with the newest key repeating as a Mac's own keyboard repeats it (``KeyRepeater``); only ⌘V
/// goes on to the system, which makes it the paste that reads what was copied here. ⌘'s own press is kept, so the line
/// about ⌘Tab can be told on coming back (``SwitchHint``). The keys row's keys come here too (``RowKeys``), through the
/// same shortcut, remaps and repeats, and every key typed goes with the modifiers latched on the row joined to those
/// held; the menu's items that send a key with ⌘ go with those held alone, as a latch left on the row must never turn
/// Quit App into logging out. What the row draws from is handed up as it changes.
final class StageKeys {
  /// What a press did.
  enum Outcome: Equatable {
    /// It goes on to the system: every press while watching, and ⌘V while controlling.
    case passOn
    /// It was the stage's: sent to the Mac, or swallowed.
    case handled
    /// The control shortcut went down: control is to be taken or given back.
    case toggle
  }

  private let choice: () -> KeyboardChoice
  /// Receives what the keys row draws from, each time it changes.
  var rowShown: (RowKeys.Shown) -> Void = { _ in }
  /// Receives the arrow going and how many have gone, each time it changes.
  var rowBeat: (RowKeys.Beat) -> Void = { _ in }
  /// Receives each key as it goes to the Mac.
  var sent: (InputMessage) -> Void = { _ in }
  private let repeater: KeyRepeater
  // The keys row's keys, its latches, Switch Apps, More's tray and Paste.
  private var row = RowKeys() {
    didSet {
      let shown = row.shown
      if shown != oldValue.shown {
        rowShown(shown)
      }
      let beat = row.beat
      if beat != oldValue.beat {
        rowBeat(beat)
      }
    }
  }
  private var reader = PressReader()
  private var remaps = Remaps(isOn: true)
  private var shortcutCatch = ShortcutCatch()
  // The keys a menu item took and sent itself, whose own ups, if they come, are swallowed.
  private var taken: Set<UInt16> = []
  // The ⌘V gone on to the system, whose paste sends it.
  private var passedPaste: Key?
  private var command: CommandPress?
  private var resigned: Duration?
  // Where keys go, while controlling.
  private var input: ViewerInput?

  /// Creates the keys, watching.
  ///
  /// - Parameters:
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What repeats are timed on.
  init(choice: @escaping () -> KeyboardChoice, clock: any Clock<Duration>) {
    self.choice = choice
    repeater = KeyRepeater(clock: clock)
    repeater.send = { [weak self] in
      self?.sendRemapped($0)
      self?.row.repeated($0.code)
    }
  }

  /// The modifiers of the modifier keys held, as their own presses showed them.
  var heldModifiers: Modifiers {
    reader.held
  }

  /// Control began: keys go to `input` from now, the modifier keys held going down first, through the remaps, so a ⌥
  /// held now comes up there after a remap as one pressed later does. The keys row begins afresh, as nothing of it is
  /// down on the Mac.
  ///
  /// - Parameter input: Where they go.
  func start(_ input: ViewerInput) {
    self.input = input
    remaps.isOn = choice().remaps
    row.letGo()
    for key in reader.heldDowns {
      sendRemapped(key)
    }
  }

  /// Control stopped: no key goes to the Mac, nothing repeats, a remap under way ends there, and a ⌘V gone on to the
  /// system pastes nothing. The let go that frees what is held there is the caller's.
  func stop() {
    input = nil
    repeater.stop()
    remaps.letGo()
    row.letGo()
    passedPaste = nil
  }

  /// The view stopped taking the keys, as its window stopped being key, the scene left, or something covered the
  /// picture: which keys are held is no longer known, as their ups go elsewhere.
  func forgetHeld() {
    reader.forget()
    shortcutCatch.forget()
    taken = []
  }

  /// A key went down.
  ///
  /// - Parameter press: The press.
  /// - Returns: What it did.
  func began(_ press: KeyPress) -> Outcome {
    guard let read = reader.read(press, down: true, periodEscapes: choice().periodEscapes) else {
      return isControlling ? .handled : .passOn
    }
    // Another input. A modifier only makes a finger's touch on the row's a hold, so a hardware ⇧ steps Switch Apps
    // back; any other key lets Switch Apps' ⌘ go first, which picks the app there.
    if read.isModifier {
      row.holdTouches()
    } else {
      sendRow(row.interrupt(held: reader.held))
    }
    let modifiers = read.modifiers.union(row.modifiers)
    if read.isModifier {
      noteCommand(read.code, down: true, at: press.time)
      send(Key(code: read.code, down: true, modifiers: modifiers))
      return isControlling ? .handled : .passOn
    }
    // A new press of a key a menu item took: that one's up isn't coming.
    taken.remove(read.code)
    if reader.held.contains(.command) {
      command?.otherKey = true
    }
    if shortcutCatch.down(read.code, modifiers: modifiers, shortcut: choice().shortcut) == .toggle {
      repeater.stop()
      return .toggle
    }
    guard isControlling else {
      return .passOn
    }
    // Told by the press's own modifiers, as only a ⌘ UIKit sees makes its paste: the row's ⌘ with a hardware V goes
    // to the Mac as its own ⌘V.
    if MenuKeys.isPaste(read.character, read.modifiers) {
      repeater.stop()
      passedPaste = Key(code: read.code, down: true, modifiers: modifiers)
      return .passOn
    }
    send(Key(code: read.code, down: true, modifiers: modifiers))
    return .handled
  }

  /// A key came up, or the system cancelled its press, as when the scene left with it held: its up goes as any up.
  ///
  /// - Parameter press: The press.
  /// - Returns: What it did.
  func ended(_ press: KeyPress) -> Outcome {
    guard let read = reader.read(press, down: false, periodEscapes: choice().periodEscapes) else {
      return isControlling ? .handled : .passOn
    }
    let modifiers = read.modifiers.union(row.modifiers)
    if read.isModifier {
      noteCommand(read.code, down: false, at: press.time)
      send(Key(code: read.code, down: false, modifiers: modifiers))
      return isControlling ? .handled : .passOn
    }
    let caught = shortcutCatch.up(read.code, modifiers: modifiers, shortcut: choice().shortcut)
    if taken.remove(read.code) != nil || caught == .swallow {
      return .handled
    }
    let up = Key(code: read.code, down: false, modifiers: modifiers)
    if let pasted = passedPaste, pasted.code == read.code {
      passedPaste = nil
      send(up)
      sendRow(row.use(held: reader.held))
      return .passOn
    }
    guard isControlling else {
      return .passOn
    }
    send(up)
    sendRow(row.use(held: reader.held))
    return .handled
  }

  /// The menu's Take Control was chosen: whether it takes or gives back control. Chosen by the shortcut's own keys, it
  /// does so once until the key comes up, however often the menu's key repeats.
  ///
  /// - Returns: Whether it toggles.
  func menuToggles() -> Bool {
    shortcutCatch.menu(held: reader.held, shortcut: choice().shortcut)
  }

  /// A menu item that sends the Mac a key with ⌘, as Switch Apps sends ⌘Tab and Quit App ⌘Q. Switch Apps' and
  /// Spotlight's own keys, the key with ⌥, take the press before any view sees it, so chosen by that key, ⌥ held and
  /// remapped, the key goes as it would have gone, through the remaps, down and at once up, and its own up, if it
  /// comes, is swallowed. Chosen otherwise, a quick ⌘ press of the key goes. Either goes with the modifiers held on a
  /// hardware keyboard alone, never the row's latches, which it leaves as they were; Switch Apps from the row ends
  /// first.
  ///
  /// - Parameter code: The key.
  func sendCommand(_ code: UInt16) {
    guard let input else {
      return
    }
    repeater.stop()
    sendRow(row.endSwitch(held: reader.held))
    let modifiers = reader.held
    if remaps.isOn, modifiers.contains(.option), Remaps.remaps(code) {
      taken.insert(code)
      for down in [true, false] {
        if let key = Key(code: code, down: down, modifiers: modifiers) {
          sendRemapped(key)
        }
      }
      return
    }
    let command = modifiers.union(.command)
    let chord = [
      Key(code: KeyCode.leftCommand, down: true, modifiers: command),
      Key(code: code, down: true, modifiers: command),
      Key(code: code, down: false, modifiers: command),
      Key(code: KeyCode.leftCommand, down: false, modifiers: modifiers),
    ]
    for key in chord.compactMap(\.self) {
      input.input(.key(key))
      sent(.key(key))
    }
  }

  /// The paste UIKit made, of a ⌘V or of its own menu's Paste: the V going down with ⌘, to send once what was copied
  /// here is read, and its up where no V seen here will send one. A ⌘V that went on to the system comes up as any key
  /// does. Otherwise the menu's key took the ⌘V before the stage saw it, or the person chose Paste: the up goes at
  /// once, and a V's own up, if it comes, is swallowed. That up goes with the modifiers left held, ⌘ only if a hardware
  /// keyboard holds it, so the Mac's next click isn't a ⌘-click.
  ///
  /// - Returns: The keys, while controlling.
  func paste() -> (down: Key, up: Key?)? {
    guard isControlling else {
      return nil
    }
    if let passedPaste {
      return (passedPaste, nil)
    }
    let held = reader.held.union(row.modifiers)
    guard let down = Key(code: KeyCode.v, down: true, modifiers: held.union(.command)) else {
      return nil
    }
    repeater.stop()
    taken.insert(KeyCode.v)
    return (down, Key(code: KeyCode.v, down: false, modifiers: held))
  }

  /// What a key of the keys row did, or the row itself: it changes as `change` says, given the modifiers a hardware
  /// keyboard holds, and the keys it returns go to the Mac in order, as a keyboard's do. The row changes whether or not
  /// the person controls the Mac, so its layout keeps up while watching; its keys go only while controlling, and the
  /// row is let go as control stops.
  ///
  /// - Parameter change: The change.
  /// - Returns: Whether the control shortcut went down among the keys.
  @discardableResult
  func row(_ change: (inout RowKeys, Modifiers) -> [Key]) -> Outcome {
    sendRow(change(&row, reader.held))
  }

  /// Whether Switch Apps from the keys row holds ⌘ while the Mac's switcher shows.
  var isSwitching: Bool {
    row.isSwitching
  }

  /// Whether a held key repeats now.
  var isRepeating: Bool {
    repeater.isRepeating
  }

  /// A finger landed on the row's Paste: its first lift pastes.
  func armRowPaste() {
    row.armPaste()
  }

  /// The finger on the row's Paste lifted: whether it pastes, as only the first lift after it landed does.
  ///
  /// - Returns: Whether it pastes.
  func takeRowPaste() -> Bool {
    row.takePaste()
  }

  /// The keys row's Paste, which read what was copied here: Switch Apps' ⌘ goes up first, and nothing repeats.
  ///
  /// - Returns: The V going down with ⌘ and the latched modifiers, to send once the copy has gone, and its up after
  ///   it; nil while watching.
  func rowPaste() -> (down: Key, up: Key)? {
    guard isControlling, let paste = row.paste(held: reader.held) else {
      return nil
    }
    repeater.stop()
    sendRow(paste.before)
    return (paste.down, paste.up)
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
    let line = SwitchHint.after(command, resigned: resigned, shown: shown)
    #if DEBUG
      // ⌘'s times against the resign, for measuring on a device the window the line is told by; in a debug build
      // alone, as no key goes to the log in a build that ships.
      let down = String(describing: command.down - resigned)
      let up = command.up.map { String(describing: $0 - resigned) } ?? "held"
      let told = line.map { String(describing: $0) } ?? "none"
      Log.stage.notice(
        "Back after a resign: ⌘ down \(down, privacy: .public), up \(up, privacy: .public), another key \(command.otherKey, privacy: .public), line \(told, privacy: .public)"
      )
    #endif
    return line
  }

  // Whether keys go to the Mac.
  private var isControlling: Bool {
    input != nil
  }

  // Keys from the keys row go to the Mac, in order, as a keyboard's go: through the control shortcut, the remaps and
  // the repeats; after the control shortcut, nothing more of them goes. Nothing goes while watching.
  @discardableResult
  private func sendRow(_ keys: [Key]) -> Outcome {
    guard isControlling else {
      return .handled
    }
    for key in keys {
      if !ModifierKeys.isModifier(key.code) {
        let shortcut = choice().shortcut
        let caught =
          key.down
          ? shortcutCatch.down(key.code, modifiers: key.modifiers, shortcut: shortcut)
          : shortcutCatch.up(key.code, modifiers: key.modifiers, shortcut: shortcut)
        if caught == .toggle {
          repeater.stop()
          return .toggle
        }
        if caught == .swallow {
          continue
        }
      }
      send(key, repeats: RowKeys.repeats(key.code))
    }
    return .handled
  }

  // ⌘ going down starts its press, unless the other ⌘ already did; the last ⌘ coming up ends it.
  private func noteCommand(_ code: UInt16, down: Bool, at time: Duration) {
    guard code == KeyCode.leftCommand || code == KeyCode.rightCommand else {
      return
    }
    if down {
      if command == nil || command?.up != nil {
        command = CommandPress(down: time)
      }
    } else if !reader.held.contains(.command) {
      command?.up = time
    }
  }

  // A key goes to the Mac while controlling, through the remaps, and the newest repeats unless it goes once.
  private func send(_ key: Key?, repeats: Bool = true) {
    guard let key, isControlling else {
      return
    }
    sendRemapped(key)
    repeater.note(key, repeats: repeats, pace: choice().pace)
  }

  // A key goes to the Mac through the remaps, as itself or with ⌥ and ⌘ swapped around it.
  private func sendRemapped(_ key: Key) {
    guard let input else {
      return
    }
    for remapped in remaps.key(key) {
      input.input(.key(remapped))
      sent(.key(remapped))
    }
  }
}
