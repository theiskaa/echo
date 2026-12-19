import EchoLink

/// Why this device says that the Macs paired before must pair again, and for how long. Pure.
package enum PairAgain: Equatable, Sendable {
  /// Its key was made anew, which also ends a list saved with the old one.
  case keyMoved
  /// The saved list was lost.
  case listLost

  /// What a launch starts saying, if anything: that this device's key was made anew, else that the saved list was
  /// lost.
  ///
  /// - Parameters:
  ///   - keyMoved: Whether this device's key was made anew in place of one Macs were paired with.
  ///   - loss: Why the saved list was given up, if it was.
  /// - Returns: Why to say it, or nil.
  package static func starts(keyMoved: Bool, loss: ListLoss?) -> PairAgain? {
    if keyMoved {
      return .keyMoved
    }
    return loss == nil ? nil : .listLost
  }

  /// Whether it is still said: across launches until a Mac is paired, so the reason for an empty list is never lost.
  ///
  /// - Parameters:
  ///   - owed: Whether it was being said.
  ///   - paired: How many Macs are paired now.
  /// - Returns: Whether to go on saying it.
  package static func stays(_ owed: Bool, paired: Int) -> Bool {
    owed && paired == 0
  }
}
