import CoreGraphics
import EchoFront
import EchoUI
import EchoWire

/// The keys row's keys as the Mac's. A key goes down as the finger lands and up as it lifts, as a real key does, so a
/// held arrow repeats; a press that ends with no lift still sends its up. Every key goes with the modifiers latched on
/// the row joined to those held on a hardware keyboard. Each modifier latches (``ModifierLatch``) and is down on the
/// Mac while latched or held; its up never carries itself, but the modifiers left after it, as the shared Mac gives
/// the next click the modifiers of the last key. A modifier held once is let go at the next key's up, a click's up or
/// a scroll's end. The arrow pad is pressed by sliding (``ArrowPad``). Switch Apps holds ⌘ down while Tab steps the
/// Mac's switcher, ⇧ latched stepping back, and any other input but a modifier lets ⌘ go first, which picks the app
/// there. Spotlight sends ⌘Space and leaves the latches as they were. What each call returns goes to the Mac in order.
/// Pure.
nonisolated struct RowKeys: Equatable {
  // The modifiers in the order their ups go, each with its key on the Mac and what it holds.
  private static let modifierKeys: [KeyRowKey] = [.control, .option, .command, .shift]

  private var latches: [KeyRowKey: ModifierLatch] = [
    .control: ModifierLatch(), .option: ModifierLatch(), .command: ModifierLatch(), .shift: ModifierLatch(),
  ]
  // The row's other keys down on the Mac, by key.
  private var down: [KeyRowKey: UInt16] = [:]
  private var pad = ArrowPad()
  // Whether Switch Apps holds ⌘ while the Mac's switcher shows.
  private var switching = false

  /// The modifiers the row holds down on the Mac.
  var modifiers: Modifiers {
    Self.modifierKeys.reduce(into: Modifiers()) { result, key in
      if isDown(key) {
        result.insert(Self.modifier(key))
      }
    }
  }

  /// Where each modifier stands, as its key draws it: ⌘ locked while Switch Apps holds it.
  var shown: [KeyRowKey: Latch] {
    var shown = latches.mapValues(\.latch)
    if switching, shown[.command] != .held {
      shown[.command] = .locked
    }
    return shown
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
    switch key {
    case .control, .option, .command, .shift:
      return pressModifier(key, at: time, held: held)
    case .switchApps:
      return switchApps(held: held)
    case .spotlight:
      return spotlight(held: held)
    case .arrows:
      // A touch on the pad starts afresh: an arrow a lost touch left down comes up.
      return pad.lift()
        .map { goUp($0, held: held) } ?? []
    case .more, .paste, .mode, .keyboard:
      return []
    default:
      return interrupt(held: held) + goDown(key, held: held)
    }
  }

  /// The finger on a key lifted, or its press ended with no lift: it comes up, and a modifier held once goes with it.
  /// A key not down sends nothing.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - time: When, for a modifier's tap or hold.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func lift(_ key: KeyRowKey, at time: Duration, held: Modifiers) -> [Key] {
    if key.isModifier {
      let before = downModifiers
      latches[key]?.lift(at: time)
      return ups(from: before, held: held)
    }
    if key == .arrows {
      return pad.lift()
        .map { goUp($0, held: held) } ?? []
    }
    return goUp(key, held: held)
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
    let ups = up.map { goUp($0, held: held) } ?? []
    let downs = down.map { interrupt(held: held) + goDown($0, held: held) } ?? []
    return ups + downs
  }

  /// VoiceOver, Full Keyboard Access or Switch Control pressed a key: a modifier steps from off to once, to locked, to
  /// off; any other key goes down and up together.
  ///
  /// - Parameters:
  ///   - key: The key.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func activate(_ key: KeyRowKey, held: Modifiers) -> [Key] {
    guard key.isModifier else {
      return press(key, at: .zero, held: held) + lift(key, at: .zero, held: held)
    }
    let before = downModifiers
    latches[key]?.step()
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
    for key in Self.modifierKeys {
      latches[key]?.interrupt()
    }
    return endSwitch(held: held)
  }

  /// Whether Switch Apps holds ⌘ while the Mac's switcher shows.
  var isSwitching: Bool {
    switching
  }

  /// Switch Apps ends, as the person tapped the picture to pick the app there: ⌘ goes up.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func endSwitch(held: Modifiers) -> [Key] {
    guard switching else {
      return []
    }
    let before = downModifiers
    switching = false
    latches[.command]?.letGo()
    return ups(from: before, held: held)
  }

  /// A key ended, a click came up or a scroll ended: each modifier held once goes up.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func use(held: Modifiers) -> [Key] {
    let before = downModifiers
    for key in Self.modifierKeys {
      latches[key]?.use()
    }
    return ups(from: before, held: held)
  }

  /// The row turned to another page: every key still down comes up, as its view went, and a finger's touch on a
  /// modifier ends. The latches stay, so ⌘ latched goes with an F-key.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func paged(held: Modifiers) -> [Key] {
    let ups = down.keys.sorted(by: Self.order)
      .flatMap { goUp($0, held: held, usesOnce: false) }
    pad = ArrowPad()
    let before = downModifiers
    for key in Self.modifierKeys {
      latches[key]?.endTouch()
    }
    return ups + self.ups(from: before, held: held)
  }

  /// The row hid: every key it holds comes up, latches and Switch Apps' ⌘ too, as nothing shows them any more.
  ///
  /// - Parameter held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  mutating func hidden(held: Modifiers) -> [Key] {
    let ups = paged(held: held)
    let before = downModifiers
    switching = false
    for key in Self.modifierKeys {
      latches[key]?.letGo()
    }
    return ups + self.ups(from: before, held: held)
  }

  /// Everything was let go on the Mac: nothing here is down any more, and nothing is sent for it.
  mutating func letGo() {
    self = RowKeys()
  }

  /// A key's code on the Mac; nil for a key that sends none itself.
  ///
  /// - Parameter key: The key.
  /// - Returns: Its code.
  static func code(_ key: KeyRowKey) -> UInt16? {
    switch key {
    case .escape: KeyCode.escape
    case .tab: KeyCode.tab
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
    case .arrows, .mode, .paste, .more, .keyboard, .switchApps, .spotlight: nil
    }
  }

  // F1 to F12's codes, by number.
  private static func function(_ number: Int) -> UInt16? {
    let row = KeyCode.functionRow
    return row.indices.contains(number - 1) ? row[number - 1] : nil
  }

  // The modifiers down on the Mac.
  private var downModifiers: Set<KeyRowKey> {
    Set(Self.modifierKeys.filter(isDown))
  }

  private func isDown(_ key: KeyRowKey) -> Bool {
    latches[key]?.isDown == true || (key == .command && switching)
  }

  private static func modifier(_ key: KeyRowKey) -> Modifiers {
    switch key {
    case .control: .control
    case .option: .option
    case .command: .command
    case .shift: .shift
    default: []
    }
  }

  // Keys still down come up in the row's order across, so what goes is the same each time.
  private static func order(_ one: KeyRowKey, _ other: KeyRowKey) -> Bool {
    (code(one) ?? 0) < (code(other) ?? 0)
  }

  // A finger on a modifier: it goes down if it wasn't. On ⌘ while Switch Apps holds it, ⌘ goes up instead, which picks
  // the app there, and the touch is that alone.
  private mutating func pressModifier(_ key: KeyRowKey, at time: Duration, held: Modifiers) -> [Key] {
    if key == .command, switching {
      return endSwitch(held: held)
    }
    let before = downModifiers
    latches[key]?.press(at: time)
    return downs(from: before, held: held)
  }

  // Switch Apps: ⌘ goes down unless it is held, Tab goes down and up with it, and ⌘ stays down for the next.
  private mutating func switchApps(held: Modifiers) -> [Key] {
    for key in Self.modifierKeys {
      latches[key]?.interrupt()
    }
    let before = downModifiers
    let pressesCommand = !isDown(.command) && !held.contains(.command)
    switching = true
    var keys = pressesCommand ? downs(from: before, held: held) : []
    keys += tap(KeyCode.tab, modifiers.union(held))
    return keys + use(held: held)
  }

  // Spotlight: ⌘Space, ⌘ down and up around it unless it is held, and nothing else let go.
  private mutating func spotlight(held: Modifiers) -> [Key] {
    var keys = interrupt(held: held)
    let command = held.union(.command)
    guard !isDown(.command), !held.contains(.command) else {
      return keys + tap(KeyCode.space, command)
    }
    keys += [Key(code: KeyCode.leftCommand, down: true, modifiers: command)].compactMap(\.self)
    keys += tap(KeyCode.space, command)
    keys += [Key(code: KeyCode.leftCommand, down: false, modifiers: modifiers.union(held))].compactMap(\.self)
    return keys
  }

  // A key goes down, unless it is already.
  private mutating func goDown(_ key: KeyRowKey, held: Modifiers) -> [Key] {
    guard down[key] == nil, let code = Self.code(key),
      let sent = Key(code: code, down: true, modifiers: modifiers.union(held))
    else {
      return []
    }
    down[key] = code
    return [sent]
  }

  // A key down comes up, and, as it ended, the modifiers held once go up after it.
  private mutating func goUp(_ key: KeyRowKey, held: Modifiers, usesOnce: Bool = true) -> [Key] {
    guard let code = down.removeValue(forKey: key),
      let sent = Key(code: code, down: false, modifiers: modifiers.union(held))
    else {
      return []
    }
    return [sent] + (usesOnce ? use(held: held) : [])
  }

  // A key's down and up together.
  private func tap(_ code: UInt16, _ modifiers: Modifiers) -> [Key] {
    [true, false].compactMap { Key(code: code, down: $0, modifiers: modifiers) }
  }

  // The downs of the modifiers down now that weren't, each with the modifiers down with it.
  private func downs(from before: Set<KeyRowKey>, held: Modifiers) -> [Key] {
    let all = modifiers.union(held)
    var keys: [Key] = []
    for key in Self.modifierKeys where !before.contains(key) && isDown(key) {
      if let code = Self.code(key), let down = Key(code: code, down: true, modifiers: all) {
        keys.append(down)
      }
    }
    return keys
  }

  // The ups of the modifiers down before that aren't now, each with the modifiers left down after it, never itself.
  private func ups(from before: Set<KeyRowKey>, held: Modifiers) -> [Key] {
    var left = before
    var keys: [Key] = []
    for key in Self.modifierKeys where before.contains(key) && !isDown(key) {
      left.remove(key)
      let still = left.union(downModifiers)
        .reduce(into: held) { $0.insert(Self.modifier($1)) }
      if let code = Self.code(key), let up = Key(code: code, down: false, modifiers: still) {
        keys.append(up)
      }
    }
    return keys
  }
}
