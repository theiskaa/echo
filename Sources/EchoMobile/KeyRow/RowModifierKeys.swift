import EchoFront
import EchoUI
import EchoWire

/// The Mac's keys for the keys row's modifiers as they change: which go down or come up, in order, each with the
/// modifiers down with it. Pure.
nonisolated enum RowModifierKeys {
  /// The modifiers, in the order their keys go, each with the wire's own.
  static let order: [(key: KeyRowKey, modifier: Modifiers)] = [
    (.control, .control), (.option, .option), (.command, .command), (.shift, .shift),
  ]

  /// The downs of the modifiers down after that weren't before, each with all of those down after.
  ///
  /// - Parameters:
  ///   - before: The row's modifiers down before.
  ///   - after: Those down after.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  static func downs(from before: Modifiers, to after: Modifiers, held: Modifiers) -> [Key] {
    changed(from: before, to: after)
      .compactMap { key($0.key, down: true, with: after.union(held)) }
  }

  /// The ups of the modifiers down before that aren't after, each with the modifiers left down after it, never itself.
  ///
  /// - Parameters:
  ///   - before: The row's modifiers down before.
  ///   - after: Those down after.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  static func ups(from before: Modifiers, to after: Modifiers, held: Modifiers) -> [Key] {
    var left = before.union(after)
    return changed(from: after, to: before)
      .compactMap { modifier in
        left.remove(modifier.modifier)
        return key(modifier.key, down: false, with: left.union(held))
      }
  }

  /// The modifiers going one by one from those down before to those down after: the ups first, then the downs, each
  /// with only the modifiers down as it goes.
  ///
  /// - Parameters:
  ///   - before: The row's modifiers down before.
  ///   - after: Those down after.
  ///   - held: The modifiers a hardware keyboard holds.
  /// - Returns: The keys.
  static func flips(from before: Modifiers, to after: Modifiers, held: Modifiers) -> [Key] {
    var now = before
    let ups = changed(from: after, to: before)
      .compactMap { modifier in
        now.remove(modifier.modifier)
        return key(modifier.key, down: false, with: now.union(held))
      }
    let downs = changed(from: before, to: after)
      .compactMap { modifier in
        now.insert(modifier.modifier)
        return key(modifier.key, down: true, with: now.union(held))
      }
    return ups + downs
  }

  // The modifiers down after that weren't before.
  private static func changed(
    from before: Modifiers,
    to after: Modifiers
  ) -> [(key: KeyRowKey, modifier: Modifiers)] {
    order.filter { after.contains($0.modifier) && !before.contains($0.modifier) }
  }

  private static func key(_ key: KeyRowKey, down: Bool, with modifiers: Modifiers) -> Key? {
    KeyRowCodes.code(key)
      .flatMap { Key(code: $0, down: down, modifiers: modifiers) }
  }
}
