import EchoWire

/// The four modifiers that come in pairs, each key by its side as macOS numbers it, and the left key of each in Apple's
/// order, ⌃ ⌥ ⇧ ⌘, which is how a command presses them and how macOS writes them. Caps Lock and Fn are no pair, so
/// they are not here. Pure.
package enum ModifierSides {
  /// The left key of each modifier, in Apple's order: what goes down for a modifier nothing holds.
  package static let lefts: [(code: UInt16, modifier: Modifiers)] = [
    (KeyCode.leftControl, .control), (KeyCode.leftOption, .option), (KeyCode.leftShift, .shift),
    (KeyCode.leftCommand, .command),
  ]

  /// Each key of a pair, by code, with the modifier it holds.
  package static let sides: [UInt16: Modifiers] = [
    KeyCode.leftShift: .shift, KeyCode.rightShift: .shift, KeyCode.leftControl: .control,
    KeyCode.rightControl: .control, KeyCode.leftOption: .option, KeyCode.rightOption: .option,
    KeyCode.leftCommand: .command, KeyCode.rightCommand: .command,
  ]

  /// The modifier a key of a pair holds.
  ///
  /// - Parameter code: The key's code.
  /// - Returns: The modifier; nil for a key that is no side of a pair.
  package static func modifier(_ code: UInt16) -> Modifiers? {
    sides[code]
  }

  /// The modifiers a set of keys holds down, by either side's key among them.
  ///
  /// - Parameter codes: The keys down.
  /// - Returns: The modifiers they hold.
  package static func modifiers(of codes: some Sequence<UInt16>) -> Modifiers {
    codes.reduce(into: Modifiers()) { held, code in
      if let modifier = sides[code] {
        held.insert(modifier)
      }
    }
  }

  /// The left key of a modifier.
  ///
  /// - Parameter modifier: One modifier of a pair.
  /// - Returns: Its left key; nil for Caps Lock, Fn or more than one.
  package static func left(_ modifier: Modifiers) -> UInt16? {
    lefts.first { $0.modifier == modifier }?.code
  }
}
