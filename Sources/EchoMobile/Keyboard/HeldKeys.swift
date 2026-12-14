/// The keys down on the Mac from the stage, the modifier keys among them, each with what holds it: a hardware keyboard,
/// the keys row, the on-screen keyboard. A key is one press however many hold it: its down goes as the first takes it
/// and its up as the last lets go, so two keyboards on one key never send two downs or two ups, and a key one of them
/// still holds never comes up under it. Each holder says whether it repeats the key, so the key repeats only while one
/// that does still holds it. Pure.
nonisolated struct HeldKeys: Equatable {
  /// What holds a key.
  enum Source: Equatable, Hashable {
    /// A hardware keyboard, and the paste gone on to the system.
    case keyboard
    /// The keys row.
    case row
    /// The on-screen keyboard, its Delete held and its Return and Tab.
    case screen
  }

  // Each key down, with its holders and whether each repeats it.
  private var holders: [UInt16: [Source: Bool]] = [:]

  /// Whether a key is down on the Mac.
  ///
  /// - Parameter code: The key.
  /// - Returns: Whether it is.
  func isDown(_ code: UInt16) -> Bool {
    holders[code] != nil
  }

  /// The keys down on the Mac, in code order.
  var down: [UInt16] {
    holders.keys.sorted()
  }

  /// Whether a source holds a key.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - source: What may hold it.
  /// - Returns: Whether it does.
  func holds(_ code: UInt16, from source: Source) -> Bool {
    holders[code]?[source] != nil
  }

  /// Whether a holder that repeats a key still holds it.
  ///
  /// - Parameter code: The key.
  /// - Returns: Whether one does.
  func repeats(_ code: UInt16) -> Bool {
    holders[code]?.values.contains(true) == true
  }

  /// A source pressed a key.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - source: What pressed it.
  ///   - repeats: Whether it repeats the key while it holds it.
  /// - Returns: Whether its down goes, as nothing held it.
  mutating func down(_ code: UInt16, from source: Source, repeats: Bool = false) -> Bool {
    let first = holders[code] == nil
    holders[code, default: [:]][source] = repeats
    return first
  }

  /// A source let go of a key.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - source: What let go of it.
  /// - Returns: Whether its up goes, as it held it and nothing else does.
  mutating func up(_ code: UInt16, from source: Source) -> Bool {
    guard holders[code]?.removeValue(forKey: source) != nil else {
      return false
    }
    guard holders[code]?.isEmpty == true else {
      return false
    }
    holders[code] = nil
    return true
  }

  /// A key comes up, whatever holds it.
  ///
  /// - Parameter code: The key.
  /// - Returns: Whether its up goes, as it was down.
  mutating func forget(_ code: UInt16) -> Bool {
    holders.removeValue(forKey: code) != nil
  }

  /// A source let go of every key it holds, as it went.
  ///
  /// - Parameter source: What went.
  /// - Returns: The keys nothing else holds, in code order, whose ups go.
  mutating func release(_ source: Source) -> [UInt16] {
    let held = holders.keys.filter { holders[$0]?[source] != nil }
      .sorted()
    return held.filter { up($0, from: source) }
  }

  /// Every key comes up, as nothing here follows them any more.
  ///
  /// - Returns: The keys down, in code order, whose ups go.
  mutating func release() -> [UInt16] {
    defer { holders = [:] }
    return holders.keys.sorted()
  }
}
