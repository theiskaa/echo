import EchoFront
import EchoWire

/// ⌥Tab and ⌥Space, which reach Echo, go to the Mac as ⌘Tab and ⌘Space, which iPadOS keeps for its own app switcher and
/// Spotlight. From the remap until ⌥ comes up the Mac holds ⌘ in ⌥'s place, as a person's ⌘ held there would be: more
/// Tabs step through its switcher, ⇧Tab steps back, Q quits the app picked with ⌘ alone, so a ⇧ or ⌃ held never makes
/// it log out or lock the Mac, and letting go of ⌥ picks it. Only a hardware keyboard's ⌥ remaps: the keys row's ⌥ with
/// any key is the chord the person spelled out, and goes as it is, a remap's included, where it is its own beside the
/// Mac's ⌘. A key other than Tab or Space pressed with ⌥ before a remap goes as it is. A ⌘ the keyboard pressed
/// during a remap keeps the Mac's ⌘ down after ⌥ lets go, as its own.
nonisolated struct SwitcherRemap: Equatable {
  private static let starters: Set<UInt16> = [KeyCode.tab, KeyCode.space]
  private static let optionKeys: Set<UInt16> = [KeyCode.leftOption, KeyCode.rightOption]
  private static let commandKeys: Set<UInt16> = [KeyCode.leftCommand, KeyCode.rightCommand]

  /// Whether ⌥Tab and ⌥Space go as ⌘Tab and ⌘Space. On by default; off, a person can type ⌥Space's non-breaking space
  /// on the Mac. Turned off during a remap, that remap still ends as ⌥ comes up.
  var isOn: Bool

  // The ⌥ and ⌘ keys a hardware keyboard holds, the ⌥ keys the keys row holds, and whether the Mac holds ⌘ in the
  // hardware ⌥ keys' place.
  private var options: Set<UInt16> = []
  private var commands: Set<UInt16> = []
  private var rowOptions: Set<UInt16> = []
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
    note(key, fromKeyboard: fromKeyboard)
    guard remapping else {
      return starts(key, fromKeyboard: fromKeyboard) ? begin(key) : [key]
    }
    // The row's ⌥ goes as its own beside the Mac's ⌘, which its up leaves down.
    if isOption, !fromKeyboard {
      let modifiers = key.down ? key.modifiers : key.modifiers.subtracting(.option)
      return Self.keys(key.code, down: key.down, modifiers.union(.command))
    }
    // While the Mac holds ⌘ for the ⌥ keys, theirs and the left ⌘'s own presses aren't sent, until the last ⌥ is up.
    if isOption {
      guard !key.down, options.isEmpty else {
        return []
      }
      remapping = false
      // The left ⌘ held on the keyboard meanwhile holds the Mac's ⌘ from now, and lets it up as it comes up.
      guard !commands.contains(KeyCode.leftCommand) else {
        return []
      }
      // The ⌘ going up is no longer down, as a ⌘ the row holds for the next key isn't yet, unless the right ⌘ holds it;
      // ⌥ is down only while the row holds it.
      var gone: Modifiers = commands.isEmpty ? .command : []
      if rowOptions.isEmpty {
        gone.insert(.option)
      }
      return Self.keys(KeyCode.leftCommand, down: false, key.modifiers.subtracting(gone))
    }
    if key.code == KeyCode.leftCommand {
      return []
    }
    let modifiers = key.modifiers.subtracting(.option)
      .union(.command)
    // Q goes down with ⌘ alone, and comes up with what is held, so the Mac's next click keeps a ⇧ held.
    return Self.keys(key.code, down: key.down, key.code == KeyCode.q && key.down ? .command : modifiers)
  }

  /// Whether a key is one the remaps send with ⌘: Tab or Space, with ⌥ and with neither ⌘ nor ⌃.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - modifiers: The modifiers it goes with.
  /// - Returns: Whether it is.
  static func remaps(_ code: UInt16, with modifiers: Modifiers) -> Bool {
    starters.contains(code) && modifiers.contains(.option) && modifiers.isDisjoint(with: [.command, .control])
  }

  /// Everything was let go on the Mac: a remap under way ends there, and the ⌥ keys still held here are no longer held
  /// there.
  mutating func letGo() {
    keyboardGone()
    rowOptions = []
  }

  /// The hardware keyboard went: a remap under way ends there, and only the ⌥ keys the keys row holds stay held.
  mutating func keyboardGone() {
    options = []
    commands = []
    remapping = false
  }

  // A ⌥ or ⌘ went down or up: a hardware keyboard's ⌥ and ⌘, and the keys row's ⌥.
  private mutating func note(_ key: Key, fromKeyboard: Bool) {
    if Self.optionKeys.contains(key.code), fromKeyboard {
      Self.press(key, in: &options)
    } else if Self.optionKeys.contains(key.code) {
      Self.press(key, in: &rowOptions)
    } else if Self.commandKeys.contains(key.code), fromKeyboard {
      Self.press(key, in: &commands)
    }
  }

  // A key going down joins `keys`, and one coming up leaves them.
  private static func press(_ key: Key, in keys: inout Set<UInt16>) {
    if key.down {
      keys.insert(key.code)
    } else {
      keys.remove(key.code)
    }
  }

  // Whether a key starts a remap: Tab or Space going down with ⌥, and with neither ⌘ nor ⌃, while a hardware keyboard
  // holds ⌥, or pressed on one with a ⌥ the row doesn't hold, as a ⌥ held from before control began.
  private func starts(_ key: Key, fromKeyboard: Bool) -> Bool {
    isOn && key.down && Self.remaps(key.code, with: key.modifiers)
      && (!options.isEmpty || fromKeyboard && rowOptions.isEmpty)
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
