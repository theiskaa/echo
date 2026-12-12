import EchoFront
import EchoUI
import EchoWire

/// The keyboard on the stage, from whichever view takes the keys: each press it sees comes here, and it says what the
/// press did. The modifier keys are followed whenever a view takes the keys, watching too, so as control starts the
/// ones held go down on the Mac, as it never saw them go down. While controlling only ⌘V goes on to the system, which
/// makes it the paste that reads what was copied here. The menu's items that send a key with ⌘ go with the modifiers
/// held alone, as a latch left on the keys row must never turn Quit App into logging out. The on-screen keyboard's
/// Delete held goes as one held Delete (``DeleteRun``), whose up goes before any other key. Each key down on the Mac
/// has one owner of its up: the hardware keyboard, the keys row, or the on-screen keyboard's run.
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
  var rowShown: (KeyRowPresses.Shown) -> Void = { _ in }
  /// Receives the arrow going and how many have gone, each time it changes.
  var rowBeat: (KeyRowPresses.Beat) -> Void = { _ in }
  /// Receives each key as it goes to the Mac.
  var sent: (InputMessage) -> Void = { _ in }
  private let repeater: KeyRepeater
  private let clock: any Clock<Duration>
  private let elapsed: () -> Duration
  /// The on-screen keyboard's Delete held, and its runs so far.
  private(set) var deleteRun = DeleteRun()
  // Ends the Delete run once no call came for its wait.
  private var deleteEnds: Task<Void, Never>?
  // The keys row's keys, its latches, Switch Apps, More's tray and Paste.
  private var row = KeyRowPresses() {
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
  private var remaps = SwitcherRemap(isOn: true)
  private var shortcutCatch = ShortcutCatch()
  // The keys a menu item took and sent itself, whose own ups, if they come, are swallowed.
  private var taken: Set<UInt16> = []
  // The hardware keyboard's keys but its modifiers whose downs went to the Mac and whose ups haven't yet.
  private var pressed: Set<UInt16> = []
  // The ⌘V gone on to the system, whose paste sends it.
  private var passedPaste: Key?
  private var command: CommandPress?
  private var resigned: Duration?
  // Where keys go, while controlling.
  private var input: VisitInput?

  /// Creates the keys, watching.
  ///
  /// - Parameters:
  ///   - choice: Reads the person's choices for the keys.
  ///   - clock: What repeats and the held Delete's wait are timed on.
  init(choice: @escaping () -> KeyboardChoice, clock: any Clock<Duration>) {
    self.choice = choice
    self.clock = clock
    elapsed = clock.elapsed()
    repeater = KeyRepeater(clock: clock)
    repeater.send = { [weak self] in
      self?.sendRemapped($0, isRepeat: true)
      self?.row.repeated($0.code)
    }
  }

  isolated deinit {
    deleteEnds?.cancel()
  }

  /// The modifiers of the modifier keys held, as their own presses showed them.
  var heldModifiers: Modifiers {
    reader.held
  }

  /// The modifier keys held, each by its own side.
  var heldCodes: [UInt16] {
    reader.heldDowns.map(\.code)
  }

  /// The modifiers the keys row holds down on the Mac.
  var rowModifiers: Modifiers {
    row.modifiers
  }

  /// How a held key repeats: the Mac's own, as it said.
  var pace: KeyRepeatPace {
    get { repeater.pace }
    set { repeater.pace = newValue }
  }

  /// Control began: keys go to `input` from now, the modifier keys held going down first, through the remaps, so a ⌥
  /// held now comes up there after a remap as one pressed later does. The keys row begins afresh, as nothing of it is
  /// down on the Mac.
  ///
  /// - Parameter input: Where they go.
  func start(_ input: VisitInput) {
    self.input = input
    remaps.isOn = choice().remaps
    row.letGo()
    for key in reader.heldDowns {
      sendRemapped(key)
    }
  }

  /// Control stopped: no key goes to the Mac, nothing repeats, a remap under way ends there, a held Delete's run ends,
  /// and a ⌘V gone on to the system pastes nothing. The let go that frees what is held there is the caller's.
  func stop() {
    input = nil
    pressed = []
    repeater.stop()
    _ = deleteRun.end()
    deleteEnds?.cancel()
    remaps.letGo()
    row.letGo()
    passedPaste = nil
  }

  /// What holds keys here stopped being followed, as the view's window stopped being key, the keyboard went, the
  /// scene left, or something covered the picture: their ups go elsewhere, or nowhere. So everything held comes up on
  /// the Mac now, by one path: a held Delete's run ends, each hardware key held comes up, the ⌘V gone on to the system
  /// among them, then each key and latch of the keys row, then the hardware modifiers; nothing repeats any more, and a
  /// ⌘V gone on to the system pastes as the menu's Paste does.
  func forgetHeld() {
    endDelete()
    repeater.stop()
    if isControlling {
      let modifiers = row.modifiers.union(reader.held)
      for code in pressed.sorted() {
        send(Key(code: code, down: false, modifiers: modifiers))
      }
      sendRow(row.release(held: reader.held))
      for down in reader.heldDowns {
        send(Key(code: down.code, down: false, modifiers: []))
      }
    }
    pressed = []
    passedPaste = nil
    reader.forget()
    shortcutCatch.forget()
    taken = []
  }

  /// A key went down.
  ///
  /// - Returns: What it did.
  func began(_ press: KeyPress) -> Outcome {
    endDelete()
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
    if shortcutCatch.down(read.code, from: .keyboard, modifiers: modifiers, shortcut: choice().shortcut) == .toggle {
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
    // A ⌘V made with the row's ⌘ goes once, as a ⌘V held pastes once: it never repeats as raw ⌘Vs.
    send(Key(code: read.code, down: true, modifiers: modifiers), repeats: !MenuKeys.isPaste(read.character, modifiers))
    pressed.insert(read.code)
    return .handled
  }

  /// A key came up, or the system cancelled its press, as when the scene left with it held: its up goes as any up,
  /// after a held Delete's, once for the down that went.
  ///
  /// - Returns: What it did.
  func ended(_ press: KeyPress) -> Outcome {
    endDelete()
    guard let read = reader.read(press, down: false, periodEscapes: choice().periodEscapes) else {
      return isControlling ? .handled : .passOn
    }
    let modifiers = read.modifiers.union(row.modifiers)
    if read.isModifier {
      noteCommand(read.code, down: false, at: press.time)
      send(Key(code: read.code, down: false, modifiers: modifiers))
      return isControlling ? .handled : .passOn
    }
    let wasPressed = pressed.remove(read.code) != nil
    let caught = shortcutCatch.up(read.code, from: .keyboard, modifiers: modifiers, shortcut: choice().shortcut)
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
    // An up whose down never went, or that came up with everything held already, goes nowhere: one up for each down.
    guard wasPressed else {
      return .handled
    }
    send(up)
    sendRow(row.use(held: reader.held))
    return .handled
  }

  /// Delete from the on-screen keyboard: each call is one Delete on the Mac, and a run of calls one held Delete
  /// (``DeleteRun``), with the keys row's latches, which its up uses up. Nothing but the keyboard repeats it, and it
  /// never stops a key of the row or a hardware keyboard repeating. A modifier held once goes with one Delete alone.
  /// With Delete already down from the row or a hardware keyboard, whose up is that press's, the call is one more down,
  /// as a repeat; a modifier held once goes with that one and is used up, and its coming up, as any modifier's, stops
  /// the key repeating.
  func typeDelete() {
    guard isControlling else {
      return
    }
    if row.holds(KeyCode.delete) || pressed.contains(KeyCode.delete) {
      endDelete()
      let held = reader.held
      let again = Key(code: KeyCode.delete, down: true, modifiers: row.modifiers.union(held))
      if let again {
        sendRemapped(again, isRepeat: true)
      }
      if row.holdsOnce {
        sendRow(row.use(held: held))
      }
    } else if row.holdsOnce {
      deleteEnds?.cancel()
      sendDelete(deleteRun.tap())
    } else {
      sendDelete(deleteRun.call(at: elapsed()))
      endDeleteLater()
    }
  }

  /// Other input came, or the keyboard went: a held Delete comes up first, if one is down.
  func endDelete() {
    deleteEnds?.cancel()
    deleteEnds = nil
    sendDelete(deleteRun.end())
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
    endDelete()
    repeater.stop()
    sendRow(row.endSwitch(held: reader.held))
    let modifiers = reader.held
    if remaps.isOn, modifiers.contains(.option), SwitcherRemap.remaps(code) {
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
    endDelete()
    if let passedPaste {
      // V is down on the Mac from now, until its own up, or until everything held here comes up.
      pressed.insert(passedPaste.code)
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
  /// - Returns: What the keys did: ``Outcome/toggle`` when the control shortcut went down among them.
  @discardableResult
  func row(_ change: (inout KeyRowPresses, Modifiers) -> [Key]) -> Outcome {
    endDelete()
    row.shortcuts = choice().shortcuts
    return sendRow(change(&row, reader.held))
  }

  /// Whether Switch Apps from the keys row holds ⌘ while the Mac's switcher shows.
  var isSwitching: Bool {
    row.isSwitching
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
    endDelete()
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
      if !KeyCode.isModifier(key.code) {
        let shortcut = choice().shortcut
        let caught =
          key.down
          ? shortcutCatch.down(key.code, from: .row, modifiers: key.modifiers, shortcut: shortcut)
          : shortcutCatch.up(key.code, from: .row, modifiers: key.modifiers, shortcut: shortcut)
        if caught == .toggle {
          repeater.stop()
          return .toggle
        }
        if caught == .swallow {
          continue
        }
      }
      send(key, repeats: KeyRowPresses.repeats(key.code))
    }
    return .handled
  }

  // The held Delete's steps go to the Mac as keys, with the row's latches. The run is the on-screen keyboard's own: it
  // never claims or lets go of the control shortcut, and never starts or stops a repeat here. Its later downs go as a
  // held key's repeats, which a paste waiting drops; its up always goes, once, by this one path. The modifiers around
  // it, Switch Apps' ⌘ before it and a once used up after it, go as any modifier does.
  private func sendDelete(_ steps: [DeleteRun.Step]) {
    for step in steps {
      let held = reader.held
      let keys =
        switch step {
        case .down: row.deleteDown(again: false, held: held)
        case .again: row.deleteDown(again: true, held: held)
        case .up: row.deleteUp(held: held)
        }
      for key in keys {
        if key.code == KeyCode.delete {
          sendRemapped(key, isRepeat: step == .again)
        } else {
          send(key)
        }
      }
    }
  }

  // The Delete run ends once its wait passed with no call: the wait counts from the call, fixed as it came, however
  // late the main actor gets round to it.
  private func endDeleteLater() {
    deleteEnds?.cancel()
    guard let ends = deleteRun.ends else {
      deleteEnds = nil
      return
    }
    let wait = clock.wait(ends - elapsed())
    // Unstructured: waits out the Delete run's wait; cancelled by the next call or as the run ends otherwise.
    deleteEnds = Task { [weak self] in
      guard (try? await wait()) != nil, !Task.isCancelled, let self else {
        return
      }
      sendDelete(deleteRun.tick(at: elapsed()))
    }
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
    repeater.note(key, repeats: repeats)
  }

  // A key goes to the Mac through the remaps, as itself or with ⌥ and ⌘ swapped around it; a held key's repeat goes
  // as one, so a stall never replays a burst of them.
  private func sendRemapped(_ key: Key, isRepeat: Bool = false) {
    guard let input else {
      return
    }
    for remapped in remaps.key(key) {
      if isRepeat, remapped.code == key.code, remapped.down {
        input.repeated(remapped)
      } else {
        input.input(.key(remapped))
      }
      sent(.key(remapped))
    }
  }
}
