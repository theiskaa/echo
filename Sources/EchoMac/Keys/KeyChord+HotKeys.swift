import EchoFront
import EchoHost

nonisolated extension KeyChord {
  /// The chords of the shortcuts macOS lists that are on and name a key, which the control shortcut can't take.
  ///
  /// - Parameter listed: Every shortcut macOS lists, on or off.
  /// - Returns: The chords.
  static func shortcuts(_ listed: [SymbolicHotKey]) -> Set<KeyChord> {
    Set(
      listed.filter(\.enabled)
        .compactMap { listing in listing.code.map { KeyChord(keyCode: $0, modifiers: listing.modifiers) } }
    )
  }
}
