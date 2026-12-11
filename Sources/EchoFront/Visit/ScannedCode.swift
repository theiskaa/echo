/// The code a visit began with, scanned off the Mac's screen, as the visit's endings say what to do next.
package struct ScannedCode: Equatable {
  /// Whether the code is all this device knows the Mac by: it isn't paired with it.
  package var isNew: Bool
  /// Whether the code can be tried again: its minute wasn't over as the visit ended.
  package var isGood: Bool

  /// Creates the code's facts.
  package init(isNew: Bool, isGood: Bool) {
    self.isNew = isNew
    self.isGood = isGood
  }
}
