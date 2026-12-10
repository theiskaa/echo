import Carbon.HIToolbox
import EchoFront
import EchoWire

nonisolated extension KeyChord {
  // Carbon's modifier bits, as macOS's own shortcuts are listed with them.
  private static let carbonBits: [(bit: Int, modifier: Modifiers)] = [
    (cmdKey, .command), (shiftKey, .shift), (optionKey, .option), (controlKey, .control),
    (Int(kEventKeyModifierFnMask), .function),
  ]

  /// A chord as macOS lists its own shortcuts: a key code and Carbon's modifier bits.
  ///
  /// - Parameters:
  ///   - code: The key's code; one past a key's, as for a shortcut with no key, makes none.
  ///   - carbonModifiers: Carbon's modifier bits.
  /// - Returns: The chord, if it names a key.
  static func carbon(code: Int, modifiers carbonModifiers: Int) -> KeyChord? {
    guard let keyCode = UInt16(exactly: code), keyCode < UInt16.max else {
      return nil
    }
    let modifiers = carbonBits.reduce(into: Modifiers()) { result, pair in
      if carbonModifiers & pair.bit != 0 {
        result.insert(pair.modifier)
      }
    }
    return KeyChord(keyCode: keyCode, modifiers: modifiers)
  }
}
