import EchoWire

/// A key by where it is on the keyboard, with the modifiers held, as macOS keeps its own shortcuts and the event tap
/// sees keys: Caps Lock never counts, and Fn only on a key whose events don't carry it anyway, as ⌃fn F does.
package struct KeyChord: Hashable, Sendable {
  /// The modifiers a chord can have.
  package static let chordModifiers: Modifiers = [.control, .option, .shift, .command, .function]

  /// The key's code.
  package let keyCode: UInt16
  /// The modifiers held with it.
  package let modifiers: Modifiers

  /// Creates the chord, keeping only the modifiers that tell it apart.
  ///
  /// - Parameters:
  ///   - keyCode: The key's code.
  ///   - modifiers: The modifiers held.
  package init(keyCode: UInt16, modifiers: Modifiers) {
    self.keyCode = keyCode
    let counted = KeyCode.carriesFunction(keyCode) ? Self.chordModifiers.subtracting(.function) : Self.chordModifiers
    self.modifiers = modifiers.intersection(counted)
  }
}
