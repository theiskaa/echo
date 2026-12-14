import EchoFront
import EchoWire

/// ⌥Tab and ⌥Space, which reach Echo, go to the Mac as ⌘Tab and ⌘Space, which iPadOS keeps for its own app switcher and
/// Spotlight. From the remap until ⌥ comes up the Mac holds ⌘ in ⌥'s place, as a person's ⌘ held there would be: more
/// Tabs step through its switcher, ⇧Tab steps back, Q quits the app picked with ⌘ alone, so a ⇧ or ⌃ held never makes
/// it log out or lock the Mac, and letting go of ⌥ picks it. Only a hardware keyboard's ⌥ remaps: the keys row's ⌥ with
/// its Tab or Space is the chord the person spelled out, and goes as it is. A key other than Tab or Space pressed with
/// ⌥ before a remap goes as it is.
nonisolated struct SwitcherRemap: Equatable {
  private static let starters: Set<UInt16> = [KeyCode.tab, KeyCode.space]
  private static let optionKeys: Set<UInt16> = [KeyCode.leftOption, KeyCode.rightOption]

  /// Whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space. On by default; off, a person can type ⌥Space's non-breaking space
  /// on the Mac. Turned off during a remap, that remap still ends as ⌥ comes up.
  var isOn: Bool

  // The ⌥ keys held here, and whether the Mac holds ⌘ in their place.
  private var options: Set<UInt16> = []
  private var remapping = false

  /// Creates the remap.
  ///
  /// - Parameter isOn: Whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space.
  init(isOn: Bool) {
    self.isOn = isOn
  }

  /// What a key sends to the Mac.
  ///
  /// - Parameters:
  ///   - key: The key, with the modifiers it goes with.
  ///   - fromKeyboard: Whether a hardware keyboard pressed it, rather than the keys row or the on-screen keyboard.
  /// - Returns: The keys to send, in order: none, itself, or itself with ⌥ and ⌘ swapped around it.
  mutating func key(_ key: Key, fromKeyboard: Bool = true) -> [Key] {
    let isOption = Self.optionKeys.contains(key.code)
    if isOption, fromKeyboard, key.down {
      options.insert(key.code)
    } else if isOption, fromKeyboard {
      options.remove(key.code)
    }
    guard remapping else {
      return starts(key, fromKeyboard: fromKeyboard) ? begin(key) : [key]
    }
    // While the Mac holds ⌘ for the ⌥ keys, theirs and the left ⌘'s own presses aren't sent, until the last ⌥ is up.
    if isOption {
      guard fromKeyboard, !key.down, options.isEmpty else {
        return []
      }
      remapping = false
      // The ⌘ going up is no longer down, as a ⌘ the row holds for the next key isn't yet.
      return Self.keys(KeyCode.leftCommand, down: false, key.modifiers.subtracting([.option, .command]))
    }
    if key.code == KeyCode.leftCommand {
      return []
    }
    let modifiers = key.modifiers.subtracting(.option)
      .union(.command)
    return Self.keys(key.code, down: key.down, key.code == KeyCode.q ? .command : modifiers)
  }

  /// Whether a key, pressed with ⌥, is one the remaps send with ⌘: Tab or Space.
  ///
  /// - Parameter code: The key.
  /// - Returns: Whether it is.
  static func remaps(_ code: UInt16) -> Bool {
    starters.contains(code)
  }

  /// Everything was let go on the Mac: a remap under way ends there, and the ⌥ keys still held here are no longer held
  /// there.
  mutating func letGo() {
    options = []
    remapping = false
  }

  // Whether a key starts a remap: Tab or Space going down with ⌥, and with neither ⌘ nor ⌃, pressed on a hardware
  // keyboard or while one holds ⌥.
  private func starts(_ key: Key, fromKeyboard: Bool) -> Bool {
    isOn && key.down && Self.starters.contains(key.code) && key.modifiers.contains(.option)
      && (fromKeyboard || !options.isEmpty)
      && key.modifiers.isDisjoint(with: [.command, .control])
  }

  // ⌥ up on the Mac for each side held, then ⌘ down, then the key with ⌘.
  private mutating func begin(_ key: Key) -> [Key] {
    remapping = true
    let modifiers = key.modifiers.subtracting(.option)
    var left = options
    var keys: [Key] = []
    for side in options.sorted() {
      left.remove(side)
      keys += Self.keys(side, down: false, left.isEmpty ? modifiers : modifiers.union(.option))
    }
    keys += Self.keys(KeyCode.leftCommand, down: true, modifiers.union(.command))
    keys += Self.keys(key.code, down: true, modifiers.union(.command))
    return keys
  }

  private static func keys(_ code: UInt16, down: Bool, _ modifiers: Modifiers) -> [Key] {
    Key(code: code, down: down, modifiers: modifiers)
      .map { [$0] } ?? []
  }
}
