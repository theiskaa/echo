import Carbon.HIToolbox
import EchoWire

/// A system action's shortcut: a key, and exactly the modifiers that go with it, fn among them, as macOS lists its own.
struct SystemShortcut: Hashable {
  // Each modifier's own key, in the order a hand presses them.
  private static let modifierKeys: [(modifier: Modifiers, code: Int)] = [
    (.function, kVK_Function), (.control, kVK_Control), (.option, kVK_Option), (.shift, kVK_Shift),
    (.command, kVK_Command),
  ]

  /// The key's code, as macOS numbers keys.
  let code: UInt16
  /// The modifiers.
  let modifiers: Modifiers

  /// The shortcut as a keyboard types it: each of its modifiers the viewer doesn't hold goes down as its own key, the
  /// modifiers building up, then its key goes down and up with exactly its modifiers, then those keys come up in
  /// reverse, the modifiers falling back to what the viewer holds. Nothing the viewer holds goes up, and nothing it
  /// doesn't hold is left down.
  ///
  /// - Parameter held: The modifiers the viewer holds.
  /// - Returns: The keys, in order.
  func keys(holding held: Modifiers) -> [Key] {
    let pressed = Self.modifierKeys.filter { modifiers.contains($0.modifier) && !held.contains($0.modifier) }
    var down = modifiers.intersection(held)
    var keys: [Key?] = pressed.map { modifier, code in
      down.insert(modifier)
      return Key(code: UInt16(code), down: true, modifiers: down)
    }
    keys += [true, false].map { Key(code: code, down: $0, modifiers: modifiers) }
    keys += pressed.reversed()
      .map { modifier, code in
        down.remove(modifier)
        return Key(code: UInt16(code), down: false, modifiers: down.union(held))
      }
    return keys.compactMap(\.self)
  }
}
