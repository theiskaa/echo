import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// The keys row's keys as the Mac's. A key goes down as the finger lands and up as it lifts, as a real key does, so a
/// held arrow repeats; a touch the system takes, or that ends as its key goes, still sends its up and never counts as a
/// tap. Every key goes with the modifiers latched on the row joined to those held on a hardware keyboard. Each modifier
/// latches (``ModifierLatch``) and is down on the Mac while latched or held; its up never carries itself, but the
/// modifiers left after it, as the shared Mac gives the next click the modifiers of the last key. A modifier held once
/// is let go at the next key's up, a click's up or a scroll's end. The arrow pad is pressed by sliding (``ArrowPad``).
///
/// Switch Apps holds ⌘ down while Tab steps the Mac's switcher, ⇧ held stepping back, but only when nothing else holds
/// ⌘: with ⌘ already down, latched, under a finger or on a hardware keyboard, it only taps Tab, and the switcher stays
/// for as long as that ⌘ does. Any other input but a modifier, the row's ⌘ key included, ends it: ⌘ comes up first,
/// which is what picks the app there, so ⌘ is off after it whatever its latch said. Spotlight sends ⌘Space, ⌘ held
/// once going with it and no other latch. More's tray opens and closes here too, Paste pastes on the first lift after a
/// finger lands on it, and the arrow going is kept, with a count of the arrows sent, so the row lights each. Of the
/// row's keys, only the ones that move through text repeat while held, the arrows, ⌦, Page Up and Page Down
/// (``repeats(_:)``): Echo's choice for keys under a finger, which a long touch shouldn't fire again. What each call
/// returns goes to the Mac in order. Pure.
nonisolated struct RowKeys {
  /// What the row draws from: each modifier's latch, ⌘ locked while Switch Apps holds it, whether More's tray is open,
  /// and the arrow going with how many have gone.
  struct Shown: Equatable {
    /// Each modifier's latch, by its key.
    var latches: [KeyRowKey: Latch] = [:]
    /// Whether More's tray is open.
    var trayOpen = false
  }

  /// The arrow going and how many have gone, which change as fast as a held arrow repeats.
  struct Beat: Equatable {
    /// The arrow down on the Mac from the pad or its own key; nil while none is.
    var lit: KeyRowKey?
    /// How many arrows the row has sent, each repeat counted.
    var count = 0
  }

  // The modifiers, in the order their ups go.
  private enum RowModifier: CaseIterable {
    case control
    case option
    case command
    case shift

    init?(_ key: KeyRowKey) {
      switch key {
      case .control: self = .control
      case .option: self = .option
      case .command: self = .command
      case .shift: self = .shift
      default: return nil
      }
    }

    var key: KeyRowKey {
      switch self {
      case .control: .control
      case .option: .option
      case .command: .command
      case .shift: .shift
      }
    }

    var code: UInt16 {
      switch self {
      case .control: KeyCode.leftControl
      case .option: KeyCode.leftOption
      case .command: KeyCode.leftCommand
      case .shift: KeyCode.leftShift
      }
    }

    var modifier: Modifiers {
      switch self {
      case .control: .control
      case .option: .option
      case .command: .command
      case .shift: .shift
      }
    }
  }

  private var control = ModifierLatch()
  private var option = ModifierLatch()
  private var command = ModifierLatch()
  private var shift = ModifierLatch()
  // The row's other keys down on the Mac, by key.
  private var down: [KeyRowKey: UInt16] = [:]
  private var pad = ArrowPad()
  // Whether Switch Apps holds ⌘, which it pressed, while the Mac's switcher shows.
  private var switching = false
  private var trayOpen = false
  private var lit: KeyRowKey?
  private var beats = 0
  // Whether a finger landed on Paste and hasn't lifted, so its first lift pastes.
  private var pasteArmed = false

  /// The modifiers the row holds down on the Mac.
  var modifiers: Modifiers {
    Self.modifiers(of: downModifiers)
  }

  /// What the row draws from now.
  var shown: Shown {
    var latches: [KeyRowKey: Latch] = [:]
    for modifier in RowModifier.allCases {
      latches[modifier.key] = self[modifier].latch
    }
    if switching {
      latches[.command] = .locked
    }
    return Shown(latches: latches, trayOpen: trayOpen)
  }

  /// The arrow going now, and how many have gone.
  var beat: Beat {
    Beat(lit: lit, count: beats)
  }

  /// Whether Switch Apps holds ⌘ while the Mac's switcher shows.
  var isSwitching: Bool {
    switching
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
    if let modifier = RowModifier(key) {
      return press(modifier, at: time, held: held)
    }
    switch key {
    case .switchApps:
      return switchApps(held: held)
    case .spotlight:
      return spotlight(held: held)
    case .arrows:
      // A touch on the pad starts afresh: an arrow a lost touch left down comes up.
      return cancel(.arrows, held: held)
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
    if let modifier = RowModifier(key) {
      let before = downModifiers
      self[modifier].lift(at: time)
      return ups(from: before, held: held)
    }
    if key == .arrows {
      return pad.lift()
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
    if key == .paste {
      pasteArmed = false
    }
    if let modifier = RowModifier(key) {
      let before = downModifiers
      self[modifier].endTouch()
      return ups(from: before, held: held)
    }
    if key == .arrows {
      return pad.lift()
        .map { goUp($0, held: held, usesOnce: false) } ?? []
    }
    return goUp(key, held: held, usesOnce: false)
  }

  /// The finger on the arrow pad slid: an arrow goes down as it leaves the middle, and comes up as it returns or
  /// turns to another.
  ///
  /// - Parameters:
  ///   - translation: How far it is from where it landed.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func slide(_ translation: CGSize, held: Modifiers) -> [Key] {
    let (up, down) = pad.slide(translation)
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
    guard let modifier = RowModifier(key) else {
      return press(key, at: .zero, held: held) + lift(key, at: .zero, held: held)
    }
    if modifier == .command, switching {
      return endSwitch(held: held)
    }
    let before = downModifiers
    self[modifier].step()
    return downs(from: before, held: held) + ups(from: before, held: held)
  }

  /// The row's Paste: ⌘V with the latched modifiers, as ⌥ and ⇧ latched give ⌥⇧⌘V, Switch Apps' ⌘ going up first.
  /// V's up goes with the latched modifiers, as no key here comes up to send it; after it, ``use(held:)``.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys before it, V's down and V's up.
  mutating func paste(held: Modifiers) -> (before: [Key], down: Key, up: Key)? {
    let before = interrupt(held: held)
    let modifiers = modifiers.union(held)
    guard let down = Key(code: KeyCode.v, down: true, modifiers: modifiers.union(.command)),
      let up = Key(code: KeyCode.v, down: false, modifiers: modifiers)
    else {
      return nil
    }
    return (before, down, up)
  }

  /// Another input began, as a key from a hardware keyboard, a click or a scroll: Switch Apps' ⌘ goes up first, which
  /// picks the app there, and a touch held on a modifier is a hold.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func interrupt(held: Modifiers) -> [Key] {
    holdTouches()
    return endSwitch(held: held)
  }

  /// A modifier went down on a hardware keyboard: a touch held on one of the row's is a hold. Switch Apps goes on, so a
  /// hardware ⇧ steps the switcher back as the row's does.
  mutating func holdTouches() {
    for modifier in RowModifier.allCases {
      self[modifier].interrupt()
    }
  }

  /// Switch Apps ends, as the person clicked the picture to pick the app there: ⌘ comes up, which picks it, and its
  /// latch is off whatever it said.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func endSwitch(held: Modifiers) -> [Key] {
    guard switching else {
      return []
    }
    let before = downModifiers
    switching = false
    command.letGo()
    return ups(from: before, held: held)
  }

  /// A key ended, a click came up or a scroll ended: each modifier held once goes up.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func use(held: Modifiers) -> [Key] {
    let before = downModifiers
    for modifier in RowModifier.allCases {
      self[modifier].use()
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
    let ups = letUp(held: held)
    let before = downModifiers
    switching = false
    for modifier in RowModifier.allCases {
      self[modifier].letGo()
    }
    trayOpen = false
    pasteArmed = false
    return ups + self.ups(from: before, held: held)
  }

  /// Everything was let go on the Mac: nothing here is down any more, and nothing is sent for it. More's tray closes.
  mutating func letGo() {
    for modifier in RowModifier.allCases {
      self[modifier].letGo()
    }
    down = [:]
    pad = ArrowPad()
    switching = false
    trayOpen = false
    lit = nil
    pasteArmed = false
  }

  /// Whether a key held on the row repeats: the arrows, ⌦, Page Up and Page Down, which move through text. Esc, Tab,
  /// the F-keys, Home and End go once, however long a finger holds them, Echo's choice for keys under a finger; a
  /// hardware keyboard's keys all repeat, as a Mac's do.
  ///
  /// - Parameter code: The key's code.
  /// - Returns: Whether it repeats.
  static func repeats(_ code: UInt16) -> Bool {
    [KeyCode.left, KeyCode.right, KeyCode.up, KeyCode.down, KeyCode.forwardDelete, KeyCode.pageUp, KeyCode.pageDown]
      .contains(code)
  }

  /// A key's code on the Mac; nil for a key that sends none itself.
  ///
  /// - Parameter key: The key.
  /// - Returns: Its code.
  static func code(_ key: KeyRowKey) -> UInt16? {
    switch key {
    case .escape: KeyCode.escape
    case .tab: KeyCode.tab
    case .control, .option, .command, .shift: RowModifier(key)?.code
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
    case .arrows, .mode, .paste, .more, .keyboard, .switchApps, .spotlight, .missionControl, .appWindows, .showDesktop,
      .apps, .notificationCenter:
      nil
    }
  }

  /// The system action a key of More's tray asks the Mac for; nil for a key that is none.
  ///
  /// - Parameter key: The key.
  /// - Returns: The action.
  static func action(_ key: KeyRowKey) -> SystemAction? {
    switch key {
    case .missionControl: .missionControl
    case .appWindows: .appWindows
    case .showDesktop: .showDesktop
    case .apps: .apps
    case .notificationCenter: .notificationCenter
    default: nil
    }
  }

  // F1 to F12's codes, by number.
  private static func function(_ number: Int) -> UInt16? {
    let row = KeyCode.functionRow
    return row.indices.contains(number - 1) ? row[number - 1] : nil
  }

  private static func modifiers(of set: Set<RowModifier>) -> Modifiers {
    set.reduce(into: Modifiers()) { $0.insert($1.modifier) }
  }

  private subscript(modifier: RowModifier) -> ModifierLatch {
    get {
      switch modifier {
      case .control: control
      case .option: option
      case .command: command
      case .shift: shift
      }
    }
    set {
      switch modifier {
      case .control: control = newValue
      case .option: option = newValue
      case .command: command = newValue
      case .shift: shift = newValue
      }
    }
  }

  // The modifiers down on the Mac.
  private var downModifiers: Set<RowModifier> {
    Set(RowModifier.allCases.filter(isDown))
  }

  private func isDown(_ modifier: RowModifier) -> Bool {
    self[modifier].isDown || (modifier == .command && switching)
  }

  // Every key of the row still down comes up, in key-code order, as their views went, and a finger's touch on a
  // modifier ends; nothing held once is let go.
  private mutating func letUp(held: Modifiers) -> [Key] {
    let keys = down.sorted { $0.value < $1.value }
      .flatMap { goUp($0.key, held: held, usesOnce: false) }
    pad = ArrowPad()
    lit = nil
    let before = downModifiers
    for modifier in RowModifier.allCases {
      self[modifier].endTouch()
    }
    return keys + ups(from: before, held: held)
  }

  // A finger on a modifier: it goes down if it wasn't. On ⌘ while Switch Apps holds it, ⌘ comes up instead, which picks
  // the app there, and the touch is that alone.
  private mutating func press(_ modifier: RowModifier, at time: Duration, held: Modifiers) -> [Key] {
    if modifier == .command, switching {
      return endSwitch(held: held)
    }
    let before = downModifiers
    self[modifier].press(at: time)
    return downs(from: before, held: held)
  }

  // Switch Apps: with nothing else holding ⌘, ⌘ goes down and stays down for the next; Tab goes down and up with it.
  private mutating func switchApps(held: Modifiers) -> [Key] {
    holdTouches()
    let before = downModifiers
    var keys: [Key] = []
    if !isDown(.command), !held.contains(.command) {
      switching = true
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
    let before = downModifiers
    command.use()
    return keys + ups(from: before, held: held)
  }

  // A key goes down, unless it is already.
  private mutating func goDown(_ key: KeyRowKey, held: Modifiers) -> [Key] {
    guard down[key] == nil, let code = Self.code(key),
      let sent = Key(code: code, down: true, modifiers: modifiers.union(held))
    else {
      return []
    }
    down[key] = code
    if Self.arrows.contains(key) {
      lit = key
      beats += 1
    }
    return [sent]
  }

  // A key down comes up, and, if it ended rather than its touch, the modifiers held once go up after it.
  private mutating func goUp(_ key: KeyRowKey, held: Modifiers, usesOnce: Bool) -> [Key] {
    guard let code = down.removeValue(forKey: key),
      let sent = Key(code: code, down: false, modifiers: modifiers.union(held))
    else {
      return []
    }
    if key == lit {
      lit = nil
    }
    return [sent] + (usesOnce ? use(held: held) : [])
  }

  // The arrows' own keys, which light as they go.
  private static let arrows: Set<KeyRowKey> = [.left, .right, .up, .down]

  // A key's down and up together.
  private func tap(_ code: UInt16, _ modifiers: Modifiers) -> [Key] {
    [true, false].compactMap { Key(code: code, down: $0, modifiers: modifiers) }
  }

  // The downs of the modifiers down now that weren't, each with the modifiers down with it.
  private func downs(from before: Set<RowModifier>, held: Modifiers) -> [Key] {
    let all = modifiers.union(held)
    return RowModifier.allCases.filter { !before.contains($0) && isDown($0) }
      .compactMap { Key(code: $0.code, down: true, modifiers: all) }
  }

  // The ups of the modifiers down before that aren't now, each with the modifiers left down after it, never itself.
  private func ups(from before: Set<RowModifier>, held: Modifiers) -> [Key] {
    var left = before.union(downModifiers)
    var keys: [Key] = []
    for modifier in RowModifier.allCases where before.contains(modifier) && !isDown(modifier) {
      left.remove(modifier)
      let still = Self.modifiers(of: left)
        .union(held)
      if let up = Key(code: modifier.code, down: false, modifiers: still) {
        keys.append(up)
      }
    }
    return keys
  }
}
