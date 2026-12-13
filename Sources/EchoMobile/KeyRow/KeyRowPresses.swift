import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// The keys row's keys as the Mac's. A key goes down as the finger lands and up as it lifts, as a real key does, so a
/// held arrow repeats; a touch the system takes, or that ends as its key goes, still sends its up and never counts as a
/// tap. Every key goes with the modifiers latched on the row joined to those held on a hardware keyboard. Each modifier
/// latches (``ModifierLatch``) and is down on the Mac while latched or held; its up never carries itself, but the
/// modifiers left after it, as the shared Mac gives the next click the modifiers of the last key. A modifier held once
/// is let go at the next key's up, a click's up or a scroll's end. The arrows' joystick is pressed by sliding
/// (``ArrowSlide``).
///
/// Switch Apps holds ⌘ down while Tab steps the Mac's switcher, ⇧ held stepping back, but only when nothing else holds
/// ⌘: with ⌘ already down, latched, under a finger or on a hardware keyboard, it only taps Tab, and the switcher stays
/// for as long as that ⌘ does. Any other input but a modifier, the row's ⌘ key included, ends it: ⌘ comes up first,
/// which is what picks the app there, so ⌘ is off after it whatever its latch said. Spotlight sends ⌘Space, ⌘ held
/// once going with it and no other latch. More's tray opens and closes here too, Paste pastes on the first lift after a
/// finger lands on it, and the arrow going is kept, with a count of the arrows sent, so the row lights each. Of the
/// row's keys, only the ones that move through text repeat while held, the arrows, ⌫, ⌦, Page Up and Page Down
/// (``repeats(_:)``): Echo's choice for keys under a finger, which a long touch shouldn't fire again.
///
/// In a middle that scrolls, a key's press waits from the landing for the lift or the hold (``landed(_:at:)``); a
/// modifier waiting there goes down at once when another input comes, ahead of it, as a hold, and its press counts from
/// the landing. The person's own shortcuts press their modifiers not already down with their key and let them up after
/// it, whatever ends the key, each with the modifiers left after it. What each call returns goes to the Mac in order.
/// Pure.
nonisolated struct KeyRowPresses {
  /// What the row draws from: each modifier's latch, ⌘ locked while Switch Apps holds it, and whether More's tray is
  /// open.
  struct Shown: Equatable {
    /// Each modifier's latch, by its key.
    var latches: [KeyRowKey: Latch] = [:]
    /// Whether More's tray is open.
    var trayOpen = false
    /// The commands of the panel over the pad, while it is open; nil while it is closed.
    var commands: [MacCommand]?
    /// The command under the finger on ⌘ that opened the panel.
    var under: MacCommand?
  }

  /// The arrow going and how many have gone, which change as fast as a held arrow repeats.
  struct Beat: Equatable {
    /// The arrow down on the Mac from the joystick; nil while none is.
    var lit: KeyRowKey?
    /// How many arrows the row has sent, each repeat counted.
    var count = 0
  }

  // The modifiers, in the order their ups go, each with the wire's own.
  private static let rowModifiers: [(key: KeyRowKey, modifier: Modifiers)] = [
    (.control, .control), (.option, .option), (.command, .command), (.shift, .shift),
  ]

  /// The person's own shortcuts.
  var shortcuts: [RowShortcut] = []
  /// The Mac's commands the panel over the pad shows while ⌘ is held, in the person's order.
  var commands = CommandPanel.standard

  private var latches = Dictionary(uniqueKeysWithValues: rowModifiers.map { ($0.key, ModifierLatch()) })
  // The row's other keys down on the Mac, by key.
  private var down: [KeyRowKey: UInt16] = [:]
  // The modifiers each of the person's shortcuts down pressed with its key, which come up after it.
  private var pressedWith: [KeyRowKey: Modifiers] = [:]
  // The keys in a scrolling middle whose presses wait, each with when its finger landed and whether another input has
  // put it down.
  private var waiting: [KeyRowKey: (time: Duration, isDown: Bool)] = [:]
  private var joystick = ArrowSlide()
  /// Whether Switch Apps holds ⌘, which it pressed, while the Mac's switcher shows.
  private(set) var isSwitching = false
  private var trayOpen = false
  private var lit: KeyRowKey?
  private var beats = 0
  // Whether a finger landed on Paste and hasn't lifted, so its first lift pastes.
  private var pasteArmed = false
  /// The panel of the Mac's commands over the pad, while it is open.
  private(set) var panel: CommandPanel?
  // Where the finger on ⌘ landed, and whether since then it moved past a tap's slack or another key or the stage was
  // touched, as only a still hold of ⌘ alone opens the panel.
  private var commandLanding: CGPoint?
  private var commandShared = false
  // The command chosen on the panel and not yet run (``takeCommand()``); Paste is the row's (``takePanelPaste()``).
  private var chosen: MacCommand?
  private var panelPasted = false
  /// Switch Apps held, while a finger slides on the pad to step the Mac's switcher.
  private(set) var switcher: SwitcherSlide?
  /// How many steps a slide on the pad has made in the Mac's switcher, each one felt.
  private(set) var switcherSteps = 0

  /// The modifiers the row holds down on the Mac.
  var modifiers: Modifiers {
    Self.rowModifiers.reduce(into: pressedWith.values.reduce(Modifiers()) { $0.union($1) }) { held, modifier in
      if isDown(modifier.key) {
        held.insert(modifier.modifier)
      }
    }
  }

  /// What the row draws from now.
  var shown: Shown {
    var shown = Shown(latches: latches.mapValues(\.latch), trayOpen: trayOpen)
    shown.commands = panel?.commands
    shown.under = panel?.under
    if isSwitching {
      shown.latches[.command] = .locked
    }
    return shown
  }

  /// The arrow going now, and how many have gone.
  var beat: Beat {
    Beat(lit: lit, count: beats)
  }

  /// A finger landed on a key: it goes down. Any key but a modifier lets Switch Apps' ⌘ go first, and makes a touch
  /// held on a modifier a hold.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When, for a modifier's tap or hold.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func press(_ key: KeyRowKey, at time: Duration, held: Modifiers) -> [Key] {
    var time = time
    if key != .command {
      commandShared = true
    }
    if let waiting = waiting.removeValue(forKey: key) {
      if waiting.isDown {
        return []
      }
      time = waiting.time
    } else if key == .command {
      // ⌘ landing now starts its hold afresh; one that waited in a scrolling middle started as it landed.
      commandLanding = nil
      commandShared = false
    }
    switch key {
    case .control, .option, .command, .shift:
      return press(modifier: key, at: time, held: held)
    case .switchApps:
      let keys = switchApps(held: held)
      // Only while ⌘ stays down does the Mac's switcher show, for a slide to step or Q to quit in.
      let down = modifiers.union(held)
      switcher = down.contains(.command) ? SwitcherSlide(landed: time) : nil
      return keys
    case .spotlight:
      return spotlight(held: held)
    case .arrows:
      // A touch on the joystick starts afresh: an arrow a lost touch left down comes up.
      return cancel(.arrows, held: held)
    case .shortcut(let id):
      return interrupt(held: held) + press(shortcuts.first { $0.id == id }, as: key, held: held)
    default:
      return interrupt(held: held) + goDown(key, held: held)
    }
  }

  /// The finger on a key lifted: it comes up, a modifier's tap moves its latch on, and a modifier held once goes with a
  /// key's up. A key not down sends nothing.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When, for a modifier's tap or hold.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func lift(_ key: KeyRowKey, at time: Duration, held: Modifiers) -> [Key] {
    if key == .command, var panel, panel.following {
      let picked = panel.lift()
      self.panel = picked == nil ? panel : nil
      if let picked {
        pick(picked)
      }
      return []
    }
    if key == .switchApps {
      defer { switcher = nil }
      guard let switcher, switcher.switches(at: time) else {
        return []
      }
      return endSwitch(held: held)
    }
    if key.isModifier {
      let before = modifiers
      latches[key]?.lift(at: time)
      return ups(from: before, held: held)
    }
    if key == .arrows {
      return joystick.lift()
        .map { goUp($0, held: held, usesOnce: true) } ?? []
    }
    return goUp(key, held: held, usesOnce: true)
  }

  /// The touch on a key ended with no lift, as when the system took it or the key's view went: a key down comes up,
  /// and a finger's touch on a modifier ends as a hold does, never as a tap. Nothing held once is let go.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func cancel(_ key: KeyRowKey, held: Modifiers) -> [Key] {
    waiting[key] = nil
    if key == .paste {
      pasteArmed = false
    }
    if key == .command {
      panel?.lost()
    }
    if key == .switchApps {
      // After a lift the touch's end comes too, and the lift said already whether the switcher stays.
      guard switcher != nil else {
        return []
      }
      switcher = nil
      return endSwitch(held: held)
    }
    if key.isModifier {
      let before = modifiers
      latches[key]?.endTouch()
      return ups(from: before, held: held)
    }
    if key == .arrows {
      return joystick.lift()
        .map { goUp($0, held: held, usesOnce: false) } ?? []
    }
    return goUp(key, held: held, usesOnce: false)
  }

  /// The finger on the arrows' joystick slid: an arrow goes down as it leaves the middle, and comes up as it returns or
  /// turns to another.
  ///
  /// - Parameters:
  ///   - translation: How far it is from where it landed.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func slide(_ translation: CGSize, held: Modifiers) -> [Key] {
    let (up, down) = joystick.slide(translation)
    let ups = up.map { goUp($0, held: held, usesOnce: true) } ?? []
    let downs = down.map { interrupt(held: held) + goDown($0, held: held) } ?? []
    return ups + downs
  }

  /// VoiceOver, Full Keyboard Access or Switch Control pressed a key: a modifier steps from off to once, to locked, to
  /// off, or, on ⌘ while Switch Apps holds it, lets ⌘ go as a finger's press does; any other key goes down and up
  /// together.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func activate(_ key: KeyRowKey, held: Modifiers) -> [Key] {
    guard key.isModifier else {
      return press(key, at: .zero, held: held) + lift(key, at: .zero, held: held)
    }
    if key == .command, isSwitching {
      return endSwitch(held: held)
    }
    let before = modifiers
    latches[key]?.step()
    return downs(from: before, held: held) + ups(from: before, held: held)
  }

  /// The row's Paste: a plain ⌘V, whatever is latched or held, as a key named Paste pastes and never pastes in another
  /// way, Switch Apps' ⌘ going up first. V's up goes with the modifiers left down, as no key here comes up to send it,
  /// and a modifier held once stays for the next key.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys before it, V's down and V's up.
  mutating func paste(held: Modifiers) -> (before: [Key], down: Key, up: Key)? {
    let before = interrupt(held: held)
    guard let down = Key(code: KeyCode.v, down: true, modifiers: .command),
      let up = Key(code: KeyCode.v, down: false, modifiers: modifiers.union(held))
    else {
      return nil
    }
    return (before, down, up)
  }

  /// A key from the on-screen keyboard, Return or Tab: Switch Apps' ⌘ goes up first, then the key down and up with the
  /// latched modifiers, which a once uses up. Its Delete goes as a held Delete (``deleteDown(again:held:)``).
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func typed(_ code: UInt16, held: Modifiers) -> [Key] {
    interrupt(held: held) + tap(code, modifiers.union(held)) + use(held: held)
  }

  /// Delete from the on-screen keyboard held (``DeleteRun``): as its run begins, Switch Apps' ⌘ goes up first, then
  /// Delete goes down with the latched modifiers; as the run goes on, it goes down again with them, as a held key
  /// repeats. No once is used up until its up, and a run never begins with one held (``holdsOnce``): that call goes
  /// as one Delete alone.
  ///
  /// - Parameters:
  ///   - again: Whether the run is under way already.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func deleteDown(again: Bool, held: Modifiers) -> [Key] {
    let before = again ? [] : interrupt(held: held)
    return before + [Key(code: KeyCode.delete, down: true, modifiers: modifiers.union(held))].compactMap(\.self)
  }

  /// Whether a modifier is held once, for the next key only, so a Delete goes alone with it.
  var holdsOnce: Bool {
    latches.values.contains { $0.latch == .once }
  }

  /// Whether one of the row's keys holds `code` down on the Mac, as a key of the person's own on Delete.
  ///
  /// - Parameter code: The key.
  /// - Returns: Whether it is down.
  func holds(_ code: UInt16) -> Bool {
    down.values.contains(code)
  }

  /// The held Delete's run ended: Delete comes up, and a once is used up.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func deleteUp(held: Modifiers) -> [Key] {
    [Key(code: KeyCode.delete, down: false, modifiers: modifiers.union(held))].compactMap(\.self) + use(held: held)
  }

  /// Another input began, as a key from a hardware keyboard, a click or a scroll: Switch Apps' ⌘ goes up first, which
  /// picks the app there, and a touch held on a modifier is a hold.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func interrupt(held: Modifiers) -> [Key] {
    panel = nil
    let before = modifiers
    for (key, touch) in waiting where key.isModifier && !touch.isDown {
      latches[key]?.press(at: touch.time)
      waiting[key]?.isDown = true
    }
    let keys = downs(from: before, held: held)
    holdTouches()
    return keys + endSwitch(held: held)
  }

  /// A finger landed on a key in a middle that scrolls: its press waits for the lift or the hold, counted from now,
  /// and nothing goes yet.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When.
  mutating func landed(_ key: KeyRowKey, at time: Duration) {
    waiting[key] = (time, false)
    if key == .command {
      commandLanding = nil
    }
    commandShared = key != .command
  }

  /// A modifier went down on a hardware keyboard: a touch held on one of the row's is a hold. Switch Apps goes on, so a
  /// hardware ⇧ steps the switcher back as the row's does.
  mutating func holdTouches() {
    for key in latches.keys {
      latches[key]?.interrupt()
    }
  }

  /// Switch Apps ends, as the person clicked the picture to pick the app there: ⌘ comes up, which picks it, and its
  /// latch is off whatever it said.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func endSwitch(held: Modifiers) -> [Key] {
    switcher = nil
    guard isSwitching else {
      return []
    }
    let before = modifiers
    isSwitching = false
    latches[.command]?.letGo()
    return ups(from: before, held: held)
  }

  /// A key ended, a click came up or a scroll ended: each modifier held once goes up.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func use(held: Modifiers) -> [Key] {
    let before = modifiers
    for key in latches.keys {
      latches[key]?.use()
    }
    return ups(from: before, held: held)
  }

  /// A finger landed on Paste: its first lift pastes, once.
  mutating func armPaste() {
    pasteArmed = true
  }

  /// The finger on Paste lifted: whether it pastes, as only the first lift after it landed does.
  ///
  /// - Returns: Whether it pastes.
  mutating func takePaste() -> Bool {
    defer { pasteArmed = false }
    return pasteArmed
  }

  /// More: its tray opens, or closes. The latches stay, so ⌘ latched goes with an F-key; a key of the tray still down
  /// comes up as its view goes.
  mutating func toggleTray() {
    trayOpen.toggle()
    panel = nil
  }

  /// More's tray closes, as the person touched the picture or the Keyboard key.
  mutating func closeTray() {
    trayOpen = false
  }

  /// An arrow went again, as a held key repeats: if it is the row's arrow going, it lights again.
  ///
  /// - Parameter code: The key's code.
  mutating func repeated(_ code: UInt16) {
    if let lit, down[lit] == code {
      beats += 1
    }
  }

  /// The row hid: every key it holds comes up, latches and Switch Apps' ⌘ too, as nothing shows them any more, and
  /// More's tray is closed when it comes back.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func hidden(held: Modifiers) -> [Key] {
    trayOpen = false
    return release(held: held)
  }

  /// Every key the row holds comes up, latches and Switch Apps' ⌘ too, as the stage stopped following them; a finger
  /// still on a key sends nothing as it lifts. More's tray stays as it is.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func release(held: Modifiers) -> [Key] {
    let ups = letUp(held: held)
    let before = modifiers
    isSwitching = false
    for key in latches.keys {
      latches[key]?.letGo()
    }
    pasteArmed = false
    waiting = [:]
    forgetCommands()
    return ups + self.ups(from: before, held: held)
  }

  /// Everything was let go on the Mac: nothing here is down any more, and nothing is sent for it. More's tray closes.
  mutating func letGo() {
    for key in latches.keys {
      latches[key]?.letGo()
    }
    down = [:]
    pressedWith = [:]
    waiting = [:]
    joystick = ArrowSlide()
    isSwitching = false
    trayOpen = false
    lit = nil
    pasteArmed = false
    forgetCommands()
  }

  /// When the panel of the Mac's commands opens if the finger on ⌘ stays as it is: ``CommandPanel/hold`` after it
  /// landed, while it is still and alone, with no other input since, no switcher showing and no panel open; nil
  /// otherwise.
  var panelDue: Duration? {
    guard panel == nil, !commandShared, !isSwitching, let since = latches[.command]?.aloneSince else {
      return nil
    }
    return since + CommandPanel.hold
  }

  /// The finger on ⌘ moved: before the panel opens, past a tap's slack it is no still hold; once open, the command
  /// under it is the one its lift picks.
  ///
  /// - Parameters:
  ///   - key: The key, which only ⌘ tells.
  ///   - point: Where the finger is, in the row's room.
  mutating func moved(_ key: KeyRowKey, to point: CGPoint) {
    guard key == .command else {
      return
    }
    if panel?.following == true {
      panel?.moved(to: point)
      return
    }
    guard latches[.command]?.latch == .held else {
      return
    }
    guard let landing = commandLanding else {
      commandLanding = point
      return
    }
    if hypot(point.x - landing.x, point.y - landing.y) > StageGesture.holdSlack {
      commandShared = true
    }
  }

  /// The hold on ⌘ may have lasted: once ``panelDue`` has come, the panel of the Mac's commands opens over the pad,
  /// following the finger on ⌘, More's tray closes, and ⌘'s touch ends as a hold does, so ⌘ comes up unless latched.
  ///
  /// - Parameters:
  ///   - time: Now.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func openPanel(at time: Duration, held: Modifiers) -> [Key] {
    guard let due = panelDue, time >= due else {
      return []
    }
    let before = modifiers
    latches[.command]?.endTouch()
    trayOpen = false
    var opened = CommandPanel(commands: commands, following: true)
    if let commandLanding {
      opened.moved(to: commandLanding)
    }
    panel = opened
    return ups(from: before, held: held)
  }

  /// ⌘'s action, from VoiceOver: the panel of the Mac's commands opens, for a command to be chosen on it, and More's
  /// tray closes. ⌘'s latch stays as it is.
  mutating func showPanel() {
    trayOpen = false
    panel = CommandPanel(commands: commands, following: false)
  }

  /// The panel laid out: where each of its commands stands.
  ///
  /// - Parameter frames: Each command's frame, in the row's room.
  mutating func panelLaidOut(_ frames: [MacCommand: CGRect]) {
    panel?.laidOut(frames)
  }

  /// A command on the panel was tapped: the panel closes and the command is chosen, to go next (``takeCommand()``).
  ///
  /// - Parameter command: The command.
  mutating func choose(_ command: MacCommand) {
    guard panel != nil else {
      return
    }
    panel = nil
    pick(command)
  }

  /// The panel closes with nothing chosen.
  mutating func closePanel() {
    panel = nil
  }

  /// Whether the panel's Paste was chosen since this was last asked, which pastes what was copied here.
  ///
  /// - Returns: Whether it was.
  mutating func takePanelPaste() -> Bool {
    defer { panelPasted = false }
    return panelPasted
  }

  /// A finger landed on the pad or the picture: a touch held on one of the row's modifiers is a hold, so ⌘ held there
  /// goes with a ⌘-click and never opens the panel, and an open panel closes. With Switch Apps held, its finger steps
  /// the switcher instead, and nothing changes here.
  mutating func stageTouched() {
    guard switcher == nil else {
      return
    }
    commandShared = true
    panel = nil
    holdTouches()
  }

  /// Whether the Mac's switcher shows for Switch Apps held: its finger is down and ⌘ with it, so a slide on the pad
  /// steps it and Q quits the app picked.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: Whether it does.
  func switcherShows(held: Modifiers) -> Bool {
    let down = modifiers.union(held)
    return switcher != nil && down.contains(.command)
  }

  /// A finger on the pad slid while Switch Apps is held: the Mac's switcher steps, an app for each
  /// ``SwitcherSlide/step`` across, on with Tab and back with ⇧Tab, ⌘ held all along. The row's own ⇧ comes up for
  /// a step on and goes down for one back, then goes back as it was; a hardware keyboard's ⇧ decides alone.
  ///
  /// - Parameters:
  ///   - across: How far it slid across since it was last told, in points: right is positive.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func slideSwitcher(by across: CGFloat, held: Modifiers) -> [Key] {
    guard var switcher, switcherShows(held: held) else {
      return []
    }
    let steps = switcher.slid(by: across)
    self.switcher = switcher
    guard steps != .zero else {
      return []
    }
    let row = modifiers
    let shifted = held.contains(.shift) ? row : steps > .zero ? row.subtracting(.shift) : row.union(.shift)
    var keys = flips(from: row, to: shifted, held: held)
    for _ in 0..<abs(steps) {
      switcherSteps += 1
      keys += tap(KeyCode.tab, shifted.union(held))
    }
    return keys + flips(from: shifted, to: row, held: held)
  }

  /// The stroke on the pad that slid ended: the next counts its steps afresh.
  mutating func switcherStrokeEnded() {
    switcher?.strokeEnded()
  }

  /// The command chosen on the panel since this was last asked, to go now (``run(_:held:)``).
  ///
  /// - Returns: The command; nil for none.
  mutating func takeCommand() -> MacCommand? {
    defer { chosen = nil }
    return chosen
  }

  /// One of the Mac's commands goes with its own modifiers alone: the row's others come up and the ones it needs go
  /// down, its letter is typed, then the row's modifiers go back as they stand once a once is used up. So ⇧ latched or
  /// locked never turns Undo into Redo, and the Mac refuses a letter that would lock it or log out of it whatever a
  /// hardware keyboard holds. Switch Apps ends first.
  ///
  /// - Parameters:
  ///   - command: The command.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: How it goes.
  mutating func run(_ command: MacCommand, held: Modifiers) -> MacCommandPress {
    let (letter, with) = MacCommandKeys.chord(command)
    var before = interrupt(held: held)
    let row = modifiers
    // The row presses what the chord needs and a hardware keyboard doesn't hold.
    let during = with.subtracting(held)
      .union(row.intersection(with))
    before += flips(from: row, to: during, held: held)
    if letter == nil {
      before += tap(KeyCode.tab, during.union(held))
    }
    for key in latches.keys {
      latches[key]?.use()
    }
    let after = flips(from: during, to: modifiers, held: held)
    return MacCommandPress(before: before, letter: letter.map(String.init), after: after)
  }

  /// Whether a key held on the row repeats: the arrows, ⌫, ⌦, Page Up and Page Down, which move through text. Esc, Tab,
  /// the F-keys, Home and End go once, however long a finger holds them, Echo's choice for keys under a finger; a
  /// hardware keyboard's keys all repeat, as a Mac's do.
  ///
  /// - Parameter code: The key's code.
  /// - Returns: Whether it repeats.
  static func repeats(_ code: UInt16) -> Bool {
    [
      KeyCode.left, KeyCode.right, KeyCode.up, KeyCode.down, KeyCode.delete, KeyCode.forwardDelete, KeyCode.pageUp,
      KeyCode.pageDown,
    ]
    .contains(code)
  }

  /// A key's code on the Mac; nil for a key that sends none itself.
  ///
  /// - Returns: Its code.
  static func code(_ key: KeyRowKey) -> UInt16? {
    switch key {
    case .escape: KeyCode.escape
    case .tab: KeyCode.tab
    case .space: KeyCode.space
    case .returnKey: KeyCode.returnKey
    case .delete: KeyCode.delete
    case .control: KeyCode.leftControl
    case .option: KeyCode.leftOption
    case .command: KeyCode.leftCommand
    case .shift: KeyCode.leftShift
    case .left: KeyCode.left
    case .right: KeyCode.right
    case .up: KeyCode.up
    case .down: KeyCode.down
    case .function(let number): function(number)
    case .forwardDelete: KeyCode.forwardDelete
    case .home: KeyCode.home
    case .end: KeyCode.end
    case .pageUp: KeyCode.pageUp
    case .pageDown: KeyCode.pageDown
    case .arrows, .paste, .more, .keyboard, .switchApps, .spotlight, .missionControl, .appWindows, .showDesktop,
      .apps, .notificationCenter, .desktopLeft, .desktopRight, .lookUp, .shortcut, .customize:
      nil
    }
  }

  /// The system action a key of More's tray asks the Mac for; nil for a key that is none.
  ///
  /// - Returns: The action.
  static func action(_ key: KeyRowKey) -> SystemAction? {
    switch key {
    case .missionControl: .missionControl
    case .appWindows: .appWindows
    case .showDesktop: .showDesktop
    case .apps: .apps
    case .notificationCenter: .notificationCenter
    case .desktopLeft: .desktopLeft
    case .desktopRight: .desktopRight
    case .lookUp: .lookUp
    default: nil
    }
  }

  // A command chosen on the panel: Paste as the row's, any other to go next.
  private mutating func pick(_ command: MacCommand) {
    if command == .paste {
      panelPasted = true
    } else {
      chosen = command
    }
  }

  // The row's modifiers going from `before` to `after` on the Mac: the ups first, then the downs, each with the
  // modifiers down with it.
  private func flips(from before: Modifiers, to after: Modifiers, held: Modifiers) -> [Key] {
    var now = before
    var keys: [Key] = []
    for modifier in Self.rowModifiers where before.contains(modifier.modifier) && !after.contains(modifier.modifier) {
      now.remove(modifier.modifier)
      if let code = Self.code(modifier.key), let up = Key(code: code, down: false, modifiers: now.union(held)) {
        keys.append(up)
      }
    }
    for modifier in Self.rowModifiers where after.contains(modifier.modifier) && !before.contains(modifier.modifier) {
      now.insert(modifier.modifier)
      if let code = Self.code(modifier.key), let down = Key(code: code, down: true, modifiers: now.union(held)) {
        keys.append(down)
      }
    }
    return keys
  }

  // The panel, ⌘'s still hold, the panel's Paste and Switch Apps' slide are all forgotten.
  private mutating func forgetCommands() {
    panel = nil
    commandLanding = nil
    commandShared = false
    chosen = nil
    panelPasted = false
    switcher = nil
  }

  // F1 to F19's codes, by number.
  private static func function(_ number: Int) -> UInt16? {
    let row = KeyCode.functionRow + KeyCode.laterFunctionRow
    return row.indices.contains(number - 1) ? row[number - 1] : nil
  }

  // One of the person's shortcuts: its modifiers not already down go down, then its key, held with them until it comes
  // up; another of the row's keys holding the same key down already, it goes down once. One no longer kept, or whose
  // key is down, sends nothing.
  private mutating func press(_ shortcut: RowShortcut?, as key: KeyRowKey, held: Modifiers) -> [Key] {
    guard let shortcut, down[key] == nil, let code = Self.code(shortcut.key) else {
      return []
    }
    let before = modifiers.union(held)
    let pressing = shortcut.modifiers.subtracting(before)
    var keys: [Key] = []
    var now = before
    for modifier in Self.rowModifiers where pressing.contains(modifier.modifier) {
      now.insert(modifier.modifier)
      if let code = Self.code(modifier.key), let sent = Key(code: code, down: true, modifiers: now) {
        keys.append(sent)
      }
    }
    pressedWith[key] = pressing
    guard let sent = Key(code: code, down: true, modifiers: now) else {
      return keys
    }
    let isDown = holds(code)
    down[key] = code
    return isDown ? keys : keys + [sent]
  }

  // Whether a modifier's key is down on the Mac.
  private func isDown(_ key: KeyRowKey) -> Bool {
    latches[key]?.isDown == true || (key == .command && isSwitching)
  }

  // Every key of the row still down comes up, in key-code order, as their views went, and a finger's touch on a
  // modifier ends; nothing held once is let go.
  private mutating func letUp(held: Modifiers) -> [Key] {
    let keys = down.sorted { $0.value < $1.value }
      .flatMap { goUp($0.key, held: held, usesOnce: false) }
    joystick = ArrowSlide()
    lit = nil
    let before = modifiers
    for key in latches.keys {
      latches[key]?.endTouch()
    }
    return keys + ups(from: before, held: held)
  }

  // A finger on a modifier: it goes down if it wasn't. On ⌘ while Switch Apps holds it, ⌘ comes up instead, which picks
  // the app there, and the touch is that alone.
  private mutating func press(modifier key: KeyRowKey, at time: Duration, held: Modifiers) -> [Key] {
    if key == .command, isSwitching {
      return endSwitch(held: held)
    }
    if key == .command, panel != nil {
      // A tap on ⌘ while the panel is open only closes it.
      panel = nil
      return []
    }
    let before = modifiers
    latches[key]?.press(at: time)
    return downs(from: before, held: held)
  }

  // Switch Apps: with nothing else holding ⌘, ⌘ goes down and stays down for the next; Tab goes down and up with it.
  private mutating func switchApps(held: Modifiers) -> [Key] {
    holdTouches()
    let before = modifiers
    var keys: [Key] = []
    if !isDown(.command), !held.contains(.command) {
      isSwitching = true
      keys += downs(from: before, held: held)
    }
    keys += tap(KeyCode.tab, modifiers.union(held))
    return keys + use(held: held)
  }

  // Spotlight: ⌘Space, ⌘ down and up around it unless it is down, and ⌘ held once let go after it.
  private mutating func spotlight(held: Modifiers) -> [Key] {
    var keys = interrupt(held: held)
    let withCommand = held.union(.command)
    let pressesCommand = !isDown(.command) && !held.contains(.command)
    if pressesCommand, let down = Key(code: KeyCode.leftCommand, down: true, modifiers: withCommand) {
      keys.append(down)
    }
    keys += tap(KeyCode.space, withCommand)
    if pressesCommand, let up = Key(code: KeyCode.leftCommand, down: false, modifiers: modifiers.union(held)) {
      keys.append(up)
    }
    let before = modifiers
    latches[.command]?.use()
    return keys + ups(from: before, held: held)
  }

  // A key goes down, unless it is already, or another of the row's keys holds the same key down.
  private mutating func goDown(_ key: KeyRowKey, held: Modifiers) -> [Key] {
    guard down[key] == nil, let code = Self.code(key),
      let sent = Key(code: code, down: true, modifiers: modifiers.union(held))
    else {
      return []
    }
    let isDown = holds(code)
    down[key] = code
    if Self.arrows.contains(key) {
      lit = key
      beats += 1
    }
    return isDown ? [] : [sent]
  }

  // A key down comes up, unless another of the row's keys still holds the same key down, and, if it ended rather than
  // its touch, the modifiers held once go up after it.
  private mutating func goUp(_ key: KeyRowKey, held: Modifiers, usesOnce: Bool) -> [Key] {
    guard let code = down.removeValue(forKey: key),
      let sent = Key(code: code, down: false, modifiers: modifiers.union(held))
    else {
      return []
    }
    if key == lit {
      lit = nil
    }
    let before = modifiers
    pressedWith[key] = nil
    let up = holds(code) ? [] : [sent]
    return up + ups(from: before, held: held) + (usesOnce ? use(held: held) : [])
  }

  // The arrows' own keys, which light as they go.
  private static let arrows: Set<KeyRowKey> = [.left, .right, .up, .down]

  // A key's down and up together.
  private func tap(_ code: UInt16, _ modifiers: Modifiers) -> [Key] {
    [true, false].compactMap { Key(code: code, down: $0, modifiers: modifiers) }
  }

  // The downs of the modifiers down now that weren't, each with the modifiers down with it.
  private func downs(from before: Modifiers, held: Modifiers) -> [Key] {
    let now = modifiers
    return Self.rowModifiers.filter { now.contains($0.modifier) && !before.contains($0.modifier) }
      .compactMap { modifier in
        Self.code(modifier.key)
          .flatMap { Key(code: $0, down: true, modifiers: now.union(held)) }
      }
  }

  // The ups of the modifiers down before that aren't now, each with the modifiers left down after it, never itself.
  private func ups(from before: Modifiers, held: Modifiers) -> [Key] {
    let now = modifiers
    var left = before.union(now)
    var keys: [Key] = []
    for modifier in Self.rowModifiers where before.contains(modifier.modifier) && !now.contains(modifier.modifier) {
      left.remove(modifier.modifier)
      if let code = Self.code(modifier.key), let up = Key(code: code, down: false, modifiers: left.union(held)) {
        keys.append(up)
      }
    }
    return keys
  }
}
