import EchoWire

/// Which key types a character on this Mac's keyboard layout, for one character the viewer typed while holding a
/// modifier: the layout in use first; then, with ⌘ or ⌃ held, the ASCII-capable layout's ⌘ keys, as macOS itself reads
/// shortcuts on a layout with no Latin letters.
struct LayoutTable: Equatable, Sendable {
  /// The layout in use.
  let layout: LayoutMaps
  /// The ASCII-capable layout macOS uses beside it.
  let ascii: LayoutMaps

  /// Creates a table; with no layouts given, nothing is typed as a key.
  ///
  /// - Parameters:
  ///   - layout: The layout in use.
  ///   - ascii: The ASCII-capable layout macOS uses beside it.
  init(layout: LayoutMaps = LayoutMaps(), ascii: LayoutMaps = LayoutMaps()) {
    self.layout = layout
    self.ascii = ascii
  }

  /// The key that types `character` with the modifiers held, with ⇧ added when only ⇧ reaches it.
  ///
  /// - Parameters:
  ///   - character: The character typed.
  ///   - held: The modifiers the viewer holds.
  /// - Returns: The key's code and the modifiers it goes with; nil when no ⌘, ⌃, ⌥ or ⇧ is held, or no key types it.
  func key(for character: Character, held: Modifiers) -> (code: UInt16, modifiers: Modifiers)? {
    guard !held.isDisjoint(with: .chord) else {
      return nil
    }
    let command = held.contains(.command)
    let fallback = command || held.contains(.control)
    guard
      let found = layout.key(for: character, command: command)
        ?? (fallback ? ascii.key(for: character, command: true) : nil)
    else {
      return nil
    }
    return (found.code, found.shift ? held.union(.shift) : held)
  }

  /// Whether `code` is Q on this Mac: the key that types q while ⌘ is held on the layout in use, or, where no key does
  /// there, on the ASCII-capable one, as macOS reads a shortcut.
  ///
  /// - Parameter code: A key's code.
  /// - Returns: Whether it is.
  func isQ(_ code: UInt16) -> Bool {
    (layout.commandKey("q") ?? ascii.commandKey("q")) == code
  }
}
