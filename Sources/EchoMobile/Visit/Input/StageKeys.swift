import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// The keyboard on the stage, from whichever view takes the keys: each press it sees comes here, and it says what the
/// press did. The modifier keys are followed whenever a view takes the keys, watching too, so as control starts the
/// ones held go down on the Mac, as it never saw them go down. While controlling only ⌘V goes on to the system, which
/// makes it the paste that reads what was copied here. A named command, from the menu or the panel, goes with its own
/// modifiers alone, whatever is held or latched, so nothing held ever turns Quit App into locking the Mac or logging
/// out. The on-screen keyboard's Delete held goes as one held Delete (``DeleteRun``), whose up goes before any other
/// key.
///
/// The keys of the hardware keyboard, the keys row and the on-screen keyboard go one way: the remaps first
/// (``SwitcherRemap``), then the keys held (``HeldKeys``), modifiers among them, which make a key pressed from two
/// places one press, then the repeats, which see the key as it went, so a remapped key never repeats as raw keys and
/// never outlives what pressed it. The newest key down repeats until its up, a new key, text typed or any modifier
/// changing; a key with ⌘ is a command and never repeats, nor does a named command, a paste or the control shortcut.
/// Everything held comes up by one path (``forgetHeld()``), one up for each key the keys held say is down.
final class StageKeys {
  /// What a press did.
  enum Outcome: Equatable {
    /// It goes on to the system: every press while watching, and ⌘V while controlling.
    case passOn
    /// It was the stage's: sent to the Mac, or swallowed.
    case handled
    /// The control shortcut went down: control is to be taken or given back.
    case toggle
    /// The palette's key while controlling went down: the command palette is to open.
    case palette
    /// ⌘V while watching, which goes on to the system as every press then does, but pastes nothing on the Mac.
    case watchingPaste
  }

  private let choice: () -> KeyboardChoice
  /// Receives what the keys row draws from, each time it changes.
  var rowShown: (KeyRowDisplay) -> Void = { _ in }
  /// Receives the arrow going and how many have gone, each time it changes.
  var rowBeat: (KeyRowPresses.Beat) -> Void = { _ in }
  /// Receives each key as it goes to the Mac.
  var sent: (InputMessage) -> Void = { _ in }
  /// Receives which of Switch Apps' Tab and Spotlight's Space are down on the Mac from here, each time that changes,
  /// as either of those commands would press its key again (``sendCommand(_:)``).
  var commandKeysShown: (Set<UInt16>) -> Void = { _ in }
  private let repeater: KeyRepeater
  private let clock: any Clock<Duration>
  private let elapsed: () -> Duration
  /// The on-screen keyboard's Delete held, and its runs so far.
  private(set) var deleteRun = DeleteRun()
  // Ends the Delete run once no call came for its wait.
  private var deleteEnds: Task<Void, Never>?
  // Opens the panel of the Mac's commands once ⌘'s still hold has lasted, and when it was set to.
  private var panelOpens: Task<Void, Never>?
  private var panelArmed: Duration?
  // The keys row's keys, its latches, Switch Apps, the shortcut keys and Paste.
  private var row = KeyRowPresses() {
    didSet {
      if !rowSends {
        tellRow(since: oldValue)
      }
    }
  }
  // Whether a touch on the row is being sent: what it changed shows and is felt once its keys have gone.
  private var rowSends = false
  private var reader = PressReader()
  private var remaps = SwitcherRemap(isOn: true)
  private var shortcutCatch = ShortcutCatch()
  // The keys a menu item took and sent itself, whose own ups, if they come, are swallowed.
  private var taken: Set<UInt16> = []
  // The keys down on the Mac, the modifiers aside, each with what holds it.
  private var held = HeldKeys() {
    didSet {
      let down = commandKeysDown
      if down != Self.commandKeys.filter({ oldValue.isDown($0) }) {
        commandKeysShown(down)
      }
    }
  }
  // The keys a command of the menu presses, which it can't while they are down.
  private static let commandKeys: Set<UInt16> = [KeyCode.tab, KeyCode.space]
  // The ⌘V gone on to the system, whose paste sends it.
  private var passedPaste: Key?
  // The hardware V of the ⌘V that went on to the system and pasted nothing, until it comes up, so its repeats paste
  // nothing either.
  private var refusedPaste: UInt16?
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
    // A repeat is the key as it went, remapped already.
    repeater.send = { [weak self] in
      guard let self, goAgain($0) else {
        return
      }
      row.repeated($0.code)
    }
  }

  isolated deinit {
    deleteEnds?.cancel()
    panelOpens?.cancel()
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

  /// Which of Switch Apps' Tab and Spotlight's Space are down on the Mac from here.
  var commandKeysDown: Set<UInt16> {
    Self.commandKeys.filter { held.isDown($0) }
  }

  /// Whether a held key repeats now, on the keys' clock.
  var repeats: Bool {
    repeater.repeats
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
    // Presses seen while watching never went to the Mac, so none is a key's down there.
    shortcutCatch.controlChanged()
    for key in reader.heldDowns {
      send(key, from: .keyboard)
    }
  }

  /// Control stopped: no key goes to the Mac, nothing repeats, a remap under way ends there, a held Delete's run ends,
  /// a ⌘V gone on to the system pastes nothing, and no key seen before goes on, but a hardware press of the shortcut
  /// stays caught until its up. The let go that frees
  /// what is held there is the caller's.
  func stop() {
    input = nil
    panelOpens?.cancel()
    panelOpens = nil
    panelArmed = nil
    held = HeldKeys()
    repeater.stop()
    _ = deleteRun.end()
    deleteEnds?.cancel()
    remaps.letGo()
    row.letGo()
    passedPaste = nil
    refusedPaste = nil
    shortcutCatch.controlChanged()
  }

  /// What holds keys here stopped being followed, as the view's window stopped being key, the keyboard went, the
  /// scene left, or something covered the picture: their ups go elsewhere, or nowhere. So everything held comes up on
  /// the Mac now, by one path: a held Delete's run ends, then each key the keys held say is down comes up once, the ⌘V
  /// gone on to the system among them, then each modifier, the row's latches, the hardware's and a remap's ⌘ alike;
  /// the row's latches are let go. Nothing repeats any more, no key is the control shortcut's, and a ⌘V gone on to
  /// the system pastes as the menu's Paste does.
  func forgetHeld() {
    endDelete()
    repeater.stop()
    lift(held.release())
    _ = row.release(held: reader.held)
    remaps.letGo()
    passedPaste = nil
    refusedPaste = nil
    reader.forget()
    shortcutCatch.forget()
    taken = []
  }

  /// The hardware keyboard went, and with it the ups of what it held, which may never come: each key only it holds
  /// comes up on the Mac now, once, a remap under way ends there and nothing of it repeats, and its modifier keys are
  /// no longer known held. What the keys row and the on-screen keyboard hold stays held.
  func keyboardGone() {
    let pressed = held.down.filter { held.holds($0, from: .keyboard) }
    lift(held.release(.keyboard))
    // A key something else still holds no longer repeats unless that holder repeats it.
    for code in pressed where held.isDown(code) && !held.repeats(code) {
      repeater.lifted(code)
    }
    remaps.keyboardGone()
    passedPaste = nil
    refusedPaste = nil
    reader.forget()
    shortcutCatch.forget(.keyboard)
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
    // Q while Switch Apps is held quits the app picked in the Mac's switcher, ⌘ still held: the switcher stays, and Q
    // goes once with ⌘ alone, so a ⇧ down never makes it log out. After a tap of Switch Apps, Q is a key like any
    // other, and types q.
    let quits = read.code == KeyCode.q && row.switcherShows(held: reader.held)
    if read.isModifier {
      row.holdTouches()
    } else if !quits {
      sendRow(row.interrupt(held: reader.held))
    }
    let modifiers = quits ? .command : read.modifiers.union(row.modifiers)
    if read.isModifier {
      noteCommand(read.code, down: true, at: press.time)
      assumeHeld(read.modifiers)
      send(Key(code: read.code, down: true, modifiers: modifiers), from: .keyboard)
      return isControlling ? .handled : .passOn
    }
    // A new press of a key a menu item took: that one's up isn't coming.
    taken.remove(read.code)
    if reader.held.contains(.command) {
      command?.otherKey = true
    }
    // A chord by the press's own modifiers wins over one with the row's latched: the shortcut, then the palette's key.
    let shortcut = choice().shortcut
    let palette = PaletteShortcut.controlling
    let exact = shortcut.matches(read.code, read.modifiers)
    if isControlling, !exact, palette.matches(read.code, read.modifiers) {
      return openPalette(read.code)
    }
    let chord = exact ? read.modifiers : modifiers
    if shortcutCatch.down(read.code, from: .keyboard, modifiers: chord, shortcut: shortcut) == .toggle {
      repeater.stop()
      return .toggle
    }
    guard isControlling else {
      return MenuKeys.isPaste(read.character, read.modifiers) ? .watchingPaste : .passOn
    }
    if palette.matches(read.code, modifiers) {
      return openPalette(read.code)
    }
    assumeHeld(read.modifiers)
    // Told by the press's own modifiers, as only a ⌘ UIKit sees makes its paste: the row's ⌘ with a hardware V goes
    // to the Mac as its own ⌘V.
    if MenuKeys.isPaste(read.character, read.modifiers) {
      repeater.stop()
      passedPaste = Key(code: read.code, down: true, modifiers: modifiers)
      return .passOn
    }
    // A key with ⌘ is a command, which goes once however long it is held, as ⌘W must never close window after window
    // and a ⌘V made with the row's ⌘ pastes once; typing and moving through text, ⇧→ and ⌥Delete among them, repeat.
    guard let down = Key(code: read.code, down: true, modifiers: modifiers) else {
      return .handled
    }
    send(down, from: .keyboard, repeats: KeyRepeat.repeats(down, from: .deviceKeyboard))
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
      shortcutCatch.modifiersHeld(reader.held, shortcut: choice().shortcut)
      assumeHeld(read.modifiers)
      send(Key(code: read.code, down: false, modifiers: modifiers), from: .keyboard)
      return isControlling ? .handled : .passOn
    }
    let wasPressed = held.holds(read.code, from: .keyboard)
    let shortcut = choice().shortcut
    let chord = shortcut.matches(read.code, read.modifiers) ? read.modifiers : modifiers
    let caught = shortcutCatch.up(read.code, from: .keyboard, modifiers: chord, shortcut: shortcut)
    if taken.remove(read.code) != nil || caught == .swallow {
      return .handled
    }
    let up = Key(code: read.code, down: false, modifiers: modifiers)
    if let pasted = passedPaste, pasted.code == read.code {
      passedPaste = nil
      // A ⌘V that pasted nothing sent no V down.
      if refusedPaste == read.code {
        refusedPaste = nil
        return .passOn
      }
      send(up, from: .keyboard)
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
    send(up, from: .keyboard)
    sendRow(row.use(held: reader.held))
    return .handled
  }

  /// Delete from the on-screen keyboard: each call is one Delete on the Mac, and a run of calls one held Delete
  /// (``DeleteRun``), with the keys row's latches, which its up uses up. Nothing but the keyboard repeats it, and as
  /// the newest key it stops any other key repeating. A modifier held once goes with one Delete alone, whatever else
  /// is held. With Delete already down from the row or a hardware keyboard, it is the same press: each call is one
  /// more down, as a repeat, that key goes on repeating, and its up stays that press's.
  func typeDelete() {
    guard isControlling else {
      return
    }
    if row.holdsOnce {
      deleteEnds?.cancel()
      sendDelete(deleteRun.tap())
    } else {
      sendDelete(deleteRun.call(at: elapsed()))
      endDeleteLater()
    }
  }

  /// Return or Tab from the on-screen keyboard: Switch Apps' ⌘ goes up first, then the key down and up with the
  /// latched modifiers, which a once uses up. It is the keyboard's own, so never the control shortcut, and it goes
  /// once.
  ///
  /// - Parameter code: The key.
  func typeKey(_ code: UInt16) {
    endDelete()
    guard isControlling else {
      return
    }
    for key in row.typed(code, held: reader.held) {
      if KeyCode.isModifier(key.code) {
        send(key, from: .row)
      } else if key.down, held.isDown(key.code) {
        repeater.pressedAgain(key.code)
        pressAgain(key)
      } else {
        send(key, from: .screen, repeats: false)
      }
    }
  }

  /// Text from the on-screen keyboard goes to the Mac now, or a fix of it, which presses `codes` itself: it is the
  /// newest key, so nothing repeats any more, and each of those keys held here comes up first, as the text's own press
  /// of it lets go of it there; what held it lets go of nothing more.
  ///
  /// - Parameter codes: The keys the text presses.
  func textGoes(pressing codes: Set<UInt16>) {
    repeater.stop()
    guard isControlling else {
      return
    }
    let modifiers = row.modifiers.union(reader.held)
    for code in codes.sorted() where held.forget(code) {
      if let up = Key(code: code, down: false, modifiers: modifiers) {
        go(up)
      }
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

  /// A menu item that sends the Mac a key with ⌘, as Switch Apps sends ⌘Tab and Spotlight ⌘Space. Their own keys, the
  /// key with ⌥, take the press before any view sees it, so chosen by that key, ⌥ held and remapped, the key goes as it
  /// would have gone, through the remaps, down and at once up, and its own up, if it comes, is swallowed. Chosen
  /// otherwise, a quick ⌘ press of the key goes with ⌘ alone (``isolated(_:_:)``), the row's latches left as they
  /// were; Switch Apps from the row ends first.
  ///
  /// - Parameter code: The key.
  func sendCommand(_ code: UInt16) {
    // A key already down here would go down twice.
    guard isControlling, !held.isDown(code) else {
      return
    }
    endDelete()
    repeater.stop()
    sendRow(row.endSwitch(held: reader.held))
    let modifiers = reader.held
    if remaps.isOn, SwitcherRemap.remaps(code, with: modifiers) {
      taken.insert(code)
      for down in [true, false] {
        send(Key(code: code, down: down, modifiers: modifiers), from: .keyboard, repeats: false)
      }
      return
    }
    isolated(.command) { chord in
      for down in [true, false] {
        if let key = Key(code: code, down: down, modifiers: chord) {
          go(key)
        }
      }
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
      // V is down on the Mac from now, until its own up, or until everything held here comes up; told again, it is
      // down already.
      guard held.down(passedPaste.code, from: .keyboard) else {
        return nil
      }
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

  /// The paste UIKit made sends nothing, as a new copy here couldn't go: no V goes down on the Mac, and while the ⌘V
  /// that made it is held, its repeats paste nothing and its up goes nowhere.
  func refusePaste() {
    repeater.stop()
    refusedPaste = passedPaste?.code
  }

  /// Whether the paste UIKit makes is a repeat of a held ⌘V, which pastes nothing: not when that ⌘V pasted nothing,
  /// nor when it pasted already, its V down on the Mac until its own up. Told before anything here is read, so a copy
  /// made while it is held never stops that V's up, nor counts as pasted without going.
  var refusesPaste: Bool {
    guard let passedPaste else {
      return false
    }
    return refusedPaste == passedPaste.code || held.holds(passedPaste.code, from: .keyboard)
  }

  /// Whether a key of the keys row is one of the person's shortcuts of ⌘V, which pastes as the row's Paste does.
  ///
  /// - Returns: Whether it is.
  func pastes(_ key: KeyRowKey) -> Bool {
    guard let typed = typedShortcut(key) else {
      return false
    }
    return MenuKeys.isPaste(String(typed.character), typed.modifiers)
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
    let before = row
    rowSends = true
    defer {
      rowSends = false
      tellRow(since: before)
    }
    row.shortcuts = choice().shortcuts
    row.commands = choice().commands
    return sendRow(change(&row, reader.held))
  }

  private func tellRow(since before: KeyRowPresses) {
    let shown = row.shown
    if shown != before.shown {
      rowShown(shown)
    }
    let beat = row.beat
    if beat != before.beat {
      rowBeat(beat)
    }
  }

  /// The hold on ⌘ opens the panel of the Mac's commands once it has lasted (``KeyRowPresses/panelDue``): a wait is
  /// set, from the time of the row's last event, for what is left of it, and at its end the panel opens unless the
  /// hold changed meanwhile.
  ///
  /// - Parameter now: The time of the row's last event, on the clock its presses are timed by.
  func armPanel(now: Duration) {
    let due = row.panelDue
    guard due != panelArmed else {
      return
    }
    panelArmed = due
    panelOpens?.cancel()
    guard let due else {
      panelOpens = nil
      return
    }
    let wait = clock.wait(max(due - now, .zero))
    // Unstructured: waits out ⌘'s hold; cancelled as the hold changes or the keys go.
    panelOpens = Task { [weak self] in
      guard (try? await wait()) != nil, !Task.isCancelled, let self else {
        return
      }
      panelArmed = nil
      panelOpens = nil
      // Input that isn't the row's, as a held Delete, may have ended the hold meanwhile: then nothing changes.
      guard row.panelDue == due else {
        return
      }
      self.row { $0.openPanel(at: due, held: $1) }
    }
  }

  /// A finger landed on the pad or the picture (``KeyRowPresses/stageTouched()``).
  func stageTouched() {
    row.stageTouched()
  }

  /// Whether Switch Apps is held with the Mac's switcher showing, so a finger sliding on the pad steps it.
  var holdsSwitcher: Bool {
    row.switcherShows(held: reader.held)
  }

  /// A finger slid on the pad while Switch Apps is held: the Mac's switcher steps (``KeyRowPresses/slideSwitcher``).
  ///
  /// - Parameter across: How far it slid across since it was last told, in points: right is positive.
  /// - Returns: How many steps it made, and what its keys did: ``Outcome/toggle`` when they were the control shortcut.
  func slideSwitcher(by across: CGFloat) -> (steps: Int, outcome: Outcome) {
    let before = row.switcherSteps
    let outcome = row { $0.slideSwitcher(by: across, held: $1) }
    return (row.switcherSteps - before, outcome)
  }

  /// Q typed on the on-screen keyboard while Switch Apps is held: q goes as typed with ⌘ down, so the Mac's layout
  /// makes it its Q, which quits the app picked in the switcher.
  ///
  /// - Returns: Whether it went as that Q.
  func quitPicked() -> Bool {
    guard isControlling, row.switcherShows(held: reader.held), let q = TypedText("q") else {
      return false
    }
    endDelete()
    repeater.stop()
    type(q)
    return true
  }

  /// The command chosen on the panel since this was last asked, to go next (``run(_:)``).
  ///
  /// - Returns: The command; nil for none.
  func takeCommand() -> MacCommand? {
    row.takeCommand()
  }

  /// One of the Mac's commands goes, from the panel or the menu: Switch Apps from the row ends and a modifier held once
  /// on the row is used up first, then the command goes with exactly its own modifiers (``isolated(_:_:)``), its
  /// letter typed as the Mac's layout types it, or Switch App's Tab. It goes once, and is never the control shortcut.
  ///
  /// - Parameter command: The command.
  func run(_ command: MacCommand) {
    let (pressed, modifiers) = MacCommandKeys.chord(command)
    if case .character(let character) = pressed {
      run(character, with: modifiers)
      return
    }
    // A key already down here would go down twice.
    guard isControlling, let code = KeyRowCodes.code(pressed), !held.isDown(code) else {
      return
    }
    beginCommand()
    isolated(modifiers) { chord in
      for down in [true, false] {
        if let key = Key(code: code, down: down, modifiers: chord) {
          go(key)
        }
      }
    }
  }

  /// A shortcut of a character goes as a command does (``run(_:)``): with exactly its own modifiers, its character
  /// typed as the Mac's layout types it, once.
  ///
  /// - Parameters:
  ///   - character: The character, as it types with no modifier held.
  ///   - modifiers: Its modifiers.
  func run(_ character: Character, with modifiers: Modifiers) {
    guard isControlling, let text = TypedText(String(character)) else {
      return
    }
    beginCommand()
    isolated(modifiers) { _ in
      type(text)
    }
  }

  /// The character and modifiers of one of the person's shortcuts that holds a character.
  ///
  /// - Returns: Them; nil for any other key.
  func typedShortcut(_ key: KeyRowKey) -> (character: Character, modifiers: Modifiers)? {
    let shortcuts = choice().shortcuts
    guard case .shortcut(let id) = key, let shortcut = shortcuts.first(where: { $0.id == id }),
      case .character(let character) = shortcut.key
    else {
      return nil
    }
    return (character, shortcut.modifiers)
  }

  // Before a command: Switch Apps from the row ends, and a modifier held once on the row is used up.
  private func beginCommand() {
    endDelete()
    repeater.stop()
    sendRow(row.interrupt(held: reader.held))
    sendRow(row.use(held: reader.held))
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

  /// Whether a V is down on the Mac, or a ⌘V held on the keyboard pastes, until its own up: the row's Paste pastes
  /// nothing meanwhile, as its V would go as that one's repeat, and its up would lift it or be taken for its up.
  var holdsV: Bool {
    passedPaste != nil || held.isDown(KeyCode.v)
  }

  /// The keys row's Paste, which read what was copied here: Switch Apps' ⌘ goes up first, and nothing repeats.
  ///
  /// - Returns: The V going down with ⌘ and the latched modifiers, to send once the copy has gone, and its up after
  ///   it; nil while watching, or while a V is held (``holdsV``).
  func rowPaste() -> (down: Key, up: Key)? {
    endDelete()
    guard isControlling, !holdsV, let paste = row.paste(held: reader.held) else {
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
    return SwitchHint.after(command, resigned: resigned, shown: shown)
  }

  // Whether keys go to the Mac.
  private var isControlling: Bool {
    input != nil
  }

  // Keys from the keys row go to the Mac, in order, as a keyboard's go: through the control shortcut, then as any key.
  // After the control shortcut only the modifiers' ups among them go, so a latch it used up still comes up. Nothing
  // goes while watching.
  @discardableResult
  private func sendRow(_ keys: [Key]) -> Outcome {
    guard isControlling else {
      return .handled
    }
    var outcome = Outcome.handled
    for key in keys {
      if outcome == .toggle {
        if KeyCode.isModifier(key.code), !key.down {
          send(key, from: .row)
        }
        continue
      }
      if !KeyCode.isModifier(key.code) {
        let shortcut = choice().shortcut
        let caught =
          key.down
          ? shortcutCatch.down(key.code, from: .row, modifiers: key.modifiers, shortcut: shortcut)
          : shortcutCatch.up(key.code, from: .row, modifiers: key.modifiers, shortcut: shortcut)
        if caught == .toggle {
          repeater.stop()
          outcome = .toggle
          continue
        }
        if caught == .swallow {
          continue
        }
      }
      send(key, from: .row, repeats: KeyRepeat.repeats(key, from: .keyRow))
    }
    return outcome
  }

  // The held Delete's steps go to the Mac as keys, with the row's latches. The run is the on-screen keyboard's own: it
  // never claims or lets go of the control shortcut, and its Delete never repeats here, as the keyboard's calls are
  // its repeats. Each call is one Delete on the Mac, whatever its pace there, as each took one character here: the
  // first goes down as the newest key, which stops any other repeating, and each later one, or a first while Delete
  // is down already from other keys, goes as a fresh press, its up then its down, so Delete stays down for whatever
  // holds it. The run's up goes once nothing else holds Delete. The modifiers around it, Switch Apps' ⌘ before it and
  // a once used up after it, go as any modifier does.
  private func sendDelete(_ steps: [DeleteRun.Step]) {
    for step in steps {
      let modifiers = reader.held
      let keys =
        switch step {
        case .down: row.deleteDown(again: false, held: modifiers)
        case .again: row.deleteDown(again: true, held: modifiers)
        case .up: row.deleteUp(held: modifiers)
        }
      for key in keys {
        // The modifiers around it are the row's.
        guard key.code == KeyCode.delete else {
          send(key, from: .row)
          continue
        }
        switch step {
        case .down where held.isDown(KeyCode.delete):
          _ = held.down(KeyCode.delete, from: .screen)
          repeater.pressedAgain(KeyCode.delete)
          pressAgain(key)
        case .down, .up:
          send(key, from: .screen, repeats: false)
        case .again where key.modifiers.contains(.command):
          // ⌘Delete is a command, which goes once however long the keyboard's Delete is held.
          break
        case .again:
          pressAgain(key)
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

  // The palette's own key while controlling never reaches the Mac, its up swallowed too.
  private func openPalette(_ code: UInt16) -> Outcome {
    repeater.stop()
    taken.insert(code)
    return .palette
  }

  // A modifier a press says is held whose down never came here, as one held while something covered the picture, goes
  // down on the Mac first, so the up to come has a down to let go of; a modifier key's press tells it as an ordinary
  // key's does.
  private func assumeHeld(_ modifiers: Modifiers) {
    for down in reader.assume(modifiers) {
      send(down, from: .keyboard)
    }
  }

  // A key from `source` goes to the Mac while controlling: through the remaps, as itself or with ⌥ and ⌘ swapped
  // around it, then the keys held, which send a key's down only as the first holds it and its up only as the last
  // lets go, then the repeats. A modifier key's change stops any repeat; the newest key down repeats unless it goes
  // once or a remap changed it. An up the remap sends in its own name, ⌥ making way for ⌘ and ⌘ coming up in ⌥'s place,
  // goes whatever holds the key, as the key it came with may be another keyboard's.
  private func send(_ key: Key?, from source: HeldKeys.Source, repeats: Bool = true) {
    guard let key, isControlling else {
      return
    }
    for remapped in remaps.key(key, fromKeyboard: source == .keyboard) {
      let remapsOwn = remapped.code != key.code
      let isModifier = KeyCode.isModifier(remapped.code)
      let repeating = !isModifier && repeats && remapped.modifiers == key.modifiers
      if remapped.down {
        // The remap's own ⌘ is the hardware keyboard's ⌥'s, whatever pressed the key it came with.
        guard held.down(remapped.code, from: remapsOwn ? .keyboard : source, repeats: repeating) else {
          // The same press: it repeats from now if this holder repeats it, and any other key stops.
          if repeating {
            repeater.note(remapped)
          } else {
            repeater.pressedAgain(remapped.code)
          }
          continue
        }
        go(remapped)
        repeater.note(remapped, repeats: repeating)
      } else if remapsOwn ? held.forget(remapped.code) : held.up(remapped.code, from: source) {
        go(remapped)
        repeater.note(remapped)
      } else if !held.repeats(remapped.code) {
        // Still held, but by nothing that repeats it.
        repeater.lifted(remapped.code)
      }
    }
  }

  // A key down already goes again as a fresh press, through the remaps: its up, then its down.
  private func pressAgain(_ key: Key) {
    guard isControlling else {
      return
    }
    for remapped in remaps.key(key, fromKeyboard: false) where remapped.code == key.code {
      if let up = Key(code: remapped.code, down: false, modifiers: remapped.modifiers) {
        go(up)
      }
      go(remapped)
    }
  }

  // A named command goes with exactly its own modifiers, whatever is held here or latched on the row: each modifier
  // key down on the Mac that it doesn't use comes up, the left key of each it needs and nothing holds goes down, its
  // keys go with `chord` alone, then each goes back as it was. So a ⌃ or ⇧ held never turns Quit App into locking the
  // Mac or Undo into Redo, and every hold is held there again after it, as the keys held still say.
  private func isolated(_ chord: Modifiers, _ command: (Modifiers) -> Void) {
    let before = held.down.filter { ModifierSides.modifier($0) != nil }
    let lifted = before.filter { !chord.isSuperset(of: ModifierSides.modifier($0) ?? []) }
    let pressed = ModifierSides.lefts.filter { chord.contains($0.modifier) }
      .filter { left in !before.contains { ModifierSides.modifier($0) == left.modifier } }
      .map(\.code)
    var down = Set(before)
    let flip = { (code: UInt16, isDown: Bool) in
      if isDown {
        down.insert(code)
      } else {
        down.remove(code)
      }
      let modifiers = ModifierSides.modifiers(of: down)
      if let key = Key(code: code, down: isDown, modifiers: modifiers) {
        self.go(key)
      }
    }
    for code in lifted {
      flip(code, false)
    }
    for code in pressed {
      flip(code, true)
    }
    // With nothing to lift or press, the Mac may still go with other modifiers than those down, as after ⌘. went as a
    // bare Esc or a let go: a key of the chord comes up and goes down again, so the command's keys go with the chord.
    if lifted.isEmpty, pressed.isEmpty, input?.gives(chord) == false, let code = down.min() {
      flip(code, false)
      flip(code, true)
    }
    command(chord)
    for code in pressed.reversed() {
      flip(code, false)
    }
    for code in lifted.reversed() {
      flip(code, true)
    }
  }

  // Each of `codes`, down on the Mac until now, comes up there and stops repeating: the other keys first, with every
  // modifier still down, then the modifier keys, each with those left after it.
  private func lift(_ codes: [UInt16]) {
    guard isControlling else {
      return
    }
    var down = Set(held.down + codes)
    let modifiers = { ModifierSides.modifiers(of: down) }
    let modifierKeys = codes.filter(KeyCode.isModifier)
    for code in codes.filter({ !KeyCode.isModifier($0) }) + modifierKeys {
      down.remove(code)
      if let up = Key(code: code, down: false, modifiers: modifiers()) {
        go(up)
        repeater.note(up)
      }
    }
  }

  // A key goes to the Mac as it is.
  private func go(_ key: Key) {
    input?.input(.key(key))
    sent(.key(key))
  }

  // Text typed on the Mac with the modifiers down there.
  private func type(_ text: TypedText) {
    input?.input(.text(text))
    sent(.text(text))
  }

  // A held key's repeat goes as one, so a stall never replays a burst of them; once the key's up went there, as a let
  // go waited behind files, it repeats no more.
  private func goAgain(_ key: Key) -> Bool {
    guard input?.repeated(key) == true else {
      repeater.stop()
      return false
    }
    sent(.key(key))
    return true
  }
}
