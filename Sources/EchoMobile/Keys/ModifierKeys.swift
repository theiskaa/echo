import EchoWire

/// The modifier keys on the iPad's keyboard: the modifiers UIKit's flags say are held, as the wire writes them, and the
/// keys held, each by its side, which the flags can't tell apart. Fn is never among them: UIKit has no flag for it, and
/// iPadOS keeps the Globe key for itself.
nonisolated struct ModifierKeys: Equatable {
  /// Left Shift, as macOS numbers the key and the Mac viewer sends it.
  static let leftShift: UInt16 = 56
  /// Right Shift.
  static let rightShift: UInt16 = 60
  /// Left Control.
  static let leftControl: UInt16 = 59
  /// Right Control.
  static let rightControl: UInt16 = 62
  /// Left Option.
  static let leftOption: UInt16 = 58
  /// Right Option.
  static let rightOption: UInt16 = 61
  /// Left Command.
  static let leftCommand: UInt16 = 55
  /// Right Command.
  static let rightCommand: UInt16 = 54
  /// Caps Lock.
  static let capsLock: UInt16 = 57

  // `UIKeyModifierFlags`' bits, as `UICommand.h` declares them and an iPad Air's presses carried them on iPadOS 26.5:
  // Caps Lock 0x10000, ⌘ 0x100000. The number pad's, 0x200000, is left out, as the keypad's own codes already say it.
  private static let flagBits: [(bit: Int, modifier: Modifiers)] = [
    (0x10000, .capsLock), (0x20000, .shift), (0x40000, .control), (0x80000, .option), (0x100000, .command),
  ]
  // Each key that comes in a pair, by code, with the modifier it holds.
  private static let sides: [UInt16: Modifiers] = [
    leftShift: .shift, rightShift: .shift, leftControl: .control, rightControl: .control, leftOption: .option,
    rightOption: .option, leftCommand: .command, rightCommand: .command,
  ]

  private var held: Set<UInt16> = []

  /// The modifiers held, from UIKit's flags.
  ///
  /// - Parameter flags: A press's `modifierFlags`, as its raw value.
  /// - Returns: The wire's modifiers.
  static func modifiers(_ flags: Int) -> Modifiers {
    flagBits.reduce(into: Modifiers()) { result, pair in
      if flags & pair.bit != 0 {
        result.insert(pair.modifier)
      }
    }
  }

  /// Whether a key is a modifier key: one of a pair, or Caps Lock.
  ///
  /// - Parameter code: The key's code.
  /// - Returns: Whether it is.
  static func isModifier(_ code: UInt16) -> Bool {
    sides[code] != nil || code == capsLock
  }

  /// The modifiers the keys held make.
  var modifiers: Modifiers {
    held.reduce(into: Modifiers()) { result, code in
      if let modifier = Self.sides[code] {
        result.insert(modifier)
      }
    }
  }

  /// A key went down or up: a modifier key's side is noted, and the key goes with the modifiers held after it, as the
  /// Mac's own modifier keys carry them. UIKit's flags still hold a key's own modifier as it comes up, so without this
  /// ⌘'s up would go with ⌘ held, and the Mac's next click would be a ⌘-click. Any other key goes with its flags.
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - down: Whether it went down.
  ///   - flags: The modifiers UIKit gave the press.
  /// - Returns: The modifiers it goes with.
  mutating func note(_ code: UInt16, down: Bool, flags: Modifiers) -> Modifiers {
    guard let modifier = Self.sides[code] else {
      return flags
    }
    if down {
      held.insert(code)
    } else {
      held.remove(code)
    }
    return down || modifiers.contains(modifier) ? flags.union(modifier) : flags.subtracting(modifier)
  }

  /// A down for each modifier key held, by its own side, in the order of their codes, for control that begins while
  /// they are held: the Mac never saw them go down. Never Caps Lock, which a down would toggle there.
  var downs: [Key] {
    let modifiers = self.modifiers
    return held.sorted()
      .compactMap { Key(code: $0, down: true, modifiers: modifiers) }
  }
}
