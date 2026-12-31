import EchoFront
import EchoWire

/// What a named command goes between, so it goes with exactly its own modifiers, whatever is held here or latched on
/// the row: each modifier key down on the Mac that it doesn't use comes up, the left key of each it needs and nothing
/// holds goes down, its keys go, then each goes back as it was. So a ⌃ or ⇧ held never turns Quit App into locking the
/// Mac or Undo into Redo, and every hold is held there again after it, as the keys held still say. Pure.
nonisolated struct IsolatedChord {
  /// The modifier keys' changes before the command's keys, in order.
  private(set) var before: [Key] = []
  /// Their changes back after it, in order.
  private(set) var after: [Key] = []
  // The modifier keys down on the Mac as the changes go.
  private var down: Set<UInt16>

  /// The changes round a command.
  ///
  /// - Parameters:
  ///   - chord: The command's own modifiers.
  ///   - held: The keys down on the Mac.
  ///   - isGiven: Whether the Mac gives a key those modifiers as it is.
  init(_ chord: Modifiers, over held: [UInt16], isGiven: Bool) {
    let modifiers = held.filter { ModifierSides.modifier($0) != nil }
    let lifted = modifiers.filter { !chord.isSuperset(of: ModifierSides.modifier($0) ?? []) }
    let pressed = ModifierSides.lefts.filter { chord.contains($0.modifier) }
      .filter { left in !modifiers.contains { ModifierSides.modifier($0) == left.modifier } }
      .map(\.code)
    down = Set(modifiers)
    before = lifted.compactMap { flip($0, false) } + pressed.compactMap { flip($0, true) }
    // With nothing to lift or press, the Mac may still go with other modifiers than those down, as after ⌘. went as a
    // bare Esc or a let go: a key of the chord comes up and goes down again, so the command's keys go with the chord.
    if lifted.isEmpty, pressed.isEmpty, !isGiven, let code = down.min() {
      before = [flip(code, false), flip(code, true)].compactMap(\.self)
    }
    let releases = pressed.reversed()
    let returns = lifted.reversed()
    after = releases.compactMap { flip($0, false) } + returns.compactMap { flip($0, true) }
  }

  // A modifier key's change, with the modifiers down after it.
  private mutating func flip(_ code: UInt16, _ isDown: Bool) -> Key? {
    if isDown {
      down.insert(code)
    } else {
      down.remove(code)
    }
    return Key(code: code, down: isDown, modifiers: ModifierSides.modifiers(of: down))
  }
}
