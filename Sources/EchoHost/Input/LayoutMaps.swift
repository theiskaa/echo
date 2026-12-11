import Carbon.HIToolbox

/// What one keyboard layout types, read backwards: from a character to the key that types it, with no modifier, with
/// ⇧, with ⌘ and with ⌘⇧, since some layouts change their letters while ⌘ is held. Only the keys a person types text
/// with count, and only characters that aren't controls.
struct LayoutMaps: Equatable, Sendable {
  // The keys a person types text with: the main block's, the ISO key among them, and JIS's ¥ and _. Never the keypad's,
  // whose digits and signs the main keys type too, nor the media keys some layouts give a sign.
  // C0 and C1 controls, and delete between them.
  private static let controls = Set(UInt32(0)..<0x20)
    .union(0x7F...0x9F)
  private static let typing = Set(UInt16(0)...UInt16(kVK_ANSI_Grave))
    .union([UInt16(kVK_JIS_Yen), UInt16(kVK_JIS_Underscore)])

  private let plain: [Character: UInt16]
  private let shift: [Character: UInt16]
  private let command: [Character: UInt16]
  private let commandShift: [Character: UInt16]

  /// A layout with no keys, where nothing is typed as a key.
  init() {
    self.init(plain: [:], shift: [:], command: [:], commandShift: [:])
  }

  /// Reads a layout from what each of its keys types, by key code, in each modifier state; where two keys type the
  /// same character, the lower code wins.
  ///
  /// - Parameters:
  ///   - plain: What each key types with no modifier.
  ///   - shift: With ⇧.
  ///   - command: With ⌘.
  ///   - commandShift: With ⌘⇧.
  init(
    plain: [UInt16: String],
    shift: [UInt16: String],
    command: [UInt16: String],
    commandShift: [UInt16: String]
  ) {
    self.plain = Self.reversed(plain)
    self.shift = Self.reversed(shift)
    self.command = Self.reversed(command)
    self.commandShift = Self.reversed(commandShift)
  }

  /// The key that types `character`, and whether ⇧ goes with it. With ⌘ held, what the key types under ⌘ comes first,
  /// as an app matches its shortcuts on it, then what it types with no modifier; a key without ⇧ is preferred.
  ///
  /// - Parameters:
  ///   - character: One character.
  ///   - command: Whether ⌘ is held.
  /// - Returns: The key's code and whether ⇧ must be added; nil when no key types it.
  func key(for character: Character, command: Bool) -> (code: UInt16, shift: Bool)? {
    let lowered = character.lowercased()
    let lower = lowered.count == 1 ? lowered.first : nil
    let tries: [([Character: UInt16], Character?, Bool)] =
      command
      ? [
        (self.command, character, false), (commandShift, character, true), (self.command, lower, true),
        (plain, character, false), (shift, character, true),
      ]
      : [(plain, character, false), (shift, character, true)]
    for (map, wanted, shifted) in tries {
      if let wanted, let code = map[wanted] {
        return (code, shifted)
      }
    }
    return nil
  }

  /// The key that types `character` while ⌘ is held, as apps match their shortcuts on it.
  ///
  /// - Parameter character: One character.
  /// - Returns: The key's code; nil when no key does.
  func commandKey(_ character: Character) -> UInt16? {
    command[character] ?? commandShift[character]
  }

  private static func reversed(_ typed: [UInt16: String]) -> [Character: UInt16] {
    var keys: [Character: UInt16] = [:]
    for code in typed.keys.sorted() where typing.contains(code) {
      guard let text = typed[code], text.count == 1, let character = text.first, isTyped(character) else {
        continue
      }
      if keys[character] == nil {
        keys[character] = code
      }
    }
    return keys
  }

  private static func isTyped(_ character: Character) -> Bool {
    character.unicodeScalars.allSatisfy { !controls.contains($0.value) }
  }
}
