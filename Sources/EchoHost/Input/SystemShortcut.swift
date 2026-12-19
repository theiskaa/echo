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

  /// Whether the shortcut is on, judged against macOS's own list of shortcuts, so it may be posted: listed once and on,
  /// or listed more than once, which can't be told and is taken as on. The list says nothing of which shortcut an
  /// entry is, so only a chord it holds exactly once can be told; one it holds more than once, as the arrows' chords
  /// are held by the desktops and the window tiling shortcuts alike, can't be. Listed once and off, or not listed, it
  /// would only reach the app in front.
  ///
  /// - Parameter list: Every shortcut macOS lists, on or off, fn in their modifiers as the list gives it.
  /// - Returns: Whether it is on.
  func isOn(in list: [SymbolicHotKey]) -> Bool {
    let listings = list.filter { $0.code == code && $0.modifiers == modifiers }
    return listings.count > 1 || listings.map(\.enabled) == [true]
  }
}
