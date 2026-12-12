/// The keys down on the Mac from the stage, the modifier keys aside, each with the keys holding it: a hardware
/// keyboard, the keys row, the on-screen keyboard's Delete. A key is one press however many hold it: its down goes as
/// the first takes it and its up as the last lets go, so two keyboards on one key never send two downs or two ups, and
/// a key one of them still holds never comes up under it. Pure.
nonisolated struct HeldKeys: Equatable {
  /// What holds a key.
  enum Source: Equatable, Hashable {
    /// A hardware keyboard, and the paste gone on to the system.
    case keyboard
    /// The keys row.
    case row
    /// The on-screen keyboard's Delete held.
    case screen
  }

  private var holders: [UInt16: Set<Source>] = [:]

  /// Whether a key is down on the Mac.
  ///
  /// - Parameter code: The key.
  /// - Returns: Whether it is.
  func isDown(_ code: UInt16) -> Bool {
    holders[code] != nil
  }

  /// Whether a source holds a key.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - source: What may hold it.
  /// - Returns: Whether it does.
  func holds(_ code: UInt16, from source: Source) -> Bool {
    holders[code]?.contains(source) == true
  }

  /// A source pressed a key.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - source: What pressed it.
  /// - Returns: Whether its down goes, as nothing held it.
  mutating func down(_ code: UInt16, from source: Source) -> Bool {
    let first = holders[code] == nil
    holders[code, default: []].insert(source)
    return first
  }

  /// A source let go of a key.
  ///
  /// - Parameters:
  ///   - code: The key.
  ///   - source: What let go of it.
  /// - Returns: Whether its up goes, as it held it and nothing else does.
  mutating func up(_ code: UInt16, from source: Source) -> Bool {
    guard holders[code]?.remove(source) != nil else {
      return false
    }
    guard holders[code]?.isEmpty == true else {
      return false
    }
    holders[code] = nil
    return true
  }

  /// Every key comes up, as nothing here follows them any more.
  ///
  /// - Returns: The keys down, in code order, whose ups go.
  mutating func release() -> [UInt16] {
    defer { holders = [:] }
    return holders.keys.sorted()
  }
}
