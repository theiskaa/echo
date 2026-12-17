import EchoFront
import EchoWire

/// The modifier keys on this device's keyboard: the modifiers UIKit's flags say are held, as the wire writes them, and
/// the keys held, each by its side, which the flags can't tell apart. Fn is never among them: UIKit has no flag for it,
/// and iPadOS keeps the Globe key for itself.
nonisolated struct ModifierKeys: Equatable {
  // `UIKeyModifierFlags`' bits, as `UICommand.h` declares them and an iPad Air's presses carried them on iPadOS 26.5:
  // Caps Lock 0x10000, ⌘ 0x100000. The number pad's, 0x200000, is left out, as the keypad's own codes already say it.
  private static let flagBits: [(bit: Int, modifier: Modifiers)] = [
    (0x10000, .capsLock), (0x20000, .shift), (0x40000, .control), (0x80000, .option), (0x100000, .command),
  ]
  private var held: Set<UInt16> = []
  // The keys taken as held from a press's flags, as their own downs never came here: each stands for its modifier until
  // either of that modifier's keys comes up.
  private var assumed: Set<UInt16> = []

  /// The modifiers held, from UIKit's flags.
  ///
  /// - Parameter flags: A press's `modifierFlags`, as its raw value.
  /// - Returns: The wire's modifiers.
  static func modifiers(_ flags: Int) -> Modifiers {
    flagBits.reduce(into: Modifiers()) { result, pair in
      if flags & pair.bit != 0 {
        result.insert(pair.modifier)
      }
    }
  }

  /// The modifiers the keys held make.
  var modifiers: Modifiers {
    ModifierSides.modifiers(of: held)
  }

  /// A key went down or up: a modifier key's side is noted, and the key goes with the modifiers held after it, as the
  /// Mac's own modifier keys carry them. UIKit's flags still hold a key's own modifier as it comes up, so without this
  /// ⌘'s up would go with ⌘ held, and the Mac's next click would be a ⌘-click. Any other key goes with its flags.
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - down: Whether it went down.
  ///   - flags: The modifiers UIKit gave the press.
  /// - Returns: The modifiers it goes with.
  mutating func note(_ code: UInt16, down: Bool, flags: Modifiers) -> Modifiers {
    guard let modifier = ModifierSides.modifier(code) else {
      return flags
    }
    if down {
      held.insert(code)
    } else {
      held.remove(code)
      assumed.remove(code)
    }
    return down || modifiers.contains(modifier) ? flags.union(modifier) : flags.subtracting(modifier)
  }

  /// The key a modifier key's press counts as, while its modifier is only taken as held from a press's flags: an up of
  /// a key not held counts as the key taken as held for it, so it lets that one go; a down of the key taken as held
  /// counts as the other key of its pair, the one held all along, which goes down now, so each key's own up lets its
  /// own go. Any other press is itself, a fresh down of the other key among them.
  ///
  /// - Parameters:
  ///   - code: The key's code.
  ///   - down: Whether it went down.
  /// - Returns: The key it counts as.
  mutating func counted(_ code: UInt16, down: Bool) -> UInt16 {
    guard let modifier = ModifierSides.modifier(code) else {
      return code
    }
    guard down else {
      guard !held.contains(code) else {
        return code
      }
      return assumed.first { ModifierSides.modifier($0) == modifier } ?? code
    }
    let other = ModifierSides.sides.first { $0.value == modifier && $0.key != code }?.key
    guard assumed.contains(code), let other, !held.contains(other) else {
      return code
    }
    assumed.remove(code)
    return other
  }

  /// Takes each modifier a press's flags hold that no key held here does as held, by its left key: one held down while
  /// the keys went elsewhere, whose down was never seen. Never Caps Lock, which a down would toggle.
  ///
  /// - Parameter flags: The modifiers the press goes with.
  /// - Returns: The keys taken as held, in Apple's order, whose downs go to the Mac now.
  mutating func assume(_ flags: Modifiers) -> [UInt16] {
    let holding = modifiers
    let missing = ModifierSides.lefts
      .filter { flags.contains($0.modifier) && !holding.contains($0.modifier) }
      .map(\.code)
    held.formUnion(missing)
    assumed.formUnion(missing)
    return missing
  }

  /// A down for each modifier key held, by its own side, in the order of their codes, for control that begins while
  /// they are held: the Mac never saw them go down. Never Caps Lock, which a down would toggle there.
  var downs: [Key] {
    let modifiers = self.modifiers
    return held.sorted()
      .compactMap { Key(code: $0, down: true, modifiers: modifiers) }
  }
}
