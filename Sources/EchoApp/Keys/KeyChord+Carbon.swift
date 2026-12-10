import EchoFront
import EchoHost

nonisolated extension KeyChord {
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
    return KeyChord(keyCode: keyCode, modifiers: SymbolicHotKey.modifiers(carbonModifiers))
  }

  /// The chords of the shortcuts macOS lists that are on, which the control shortcut can't take.
  ///
  /// - Parameter listed: Every shortcut macOS lists, on or off.
  /// - Returns: The chords.
  static func shortcuts(_ listed: [SymbolicHotKey]) -> Set<KeyChord> {
    Set(
      listed.filter(\.enabled)
        .compactMap { carbon(code: $0.code, modifiers: $0.modifiers) }
    )
  }
}
