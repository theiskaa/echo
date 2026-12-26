import EchoFront

/// What of a visit's moves is felt, as the visit shown changes: a switch the person made between watching and
/// controlling, never one the Mac made, nor a visit opening, but for control coming with the first picture of one
/// opened to control; a Mac that lets this device in after a pairing began with
/// a scan, or after Try Again on a visit that ended; a password typed for a locked Mac that leaves it locked; and a
/// visit that ends with the Mac never having let this device in. Pure.
nonisolated struct VisitFeel {
  // The visit last seen; whether the Mac ever let this device in during it; and whether it came after the same Mac's
  // visit had ended, as Try Again opens it.
  private var last: VisitShown?
  private var wasLetIn = false
  private var retried = false

  /// The visit shown now, if any.
  ///
  /// - Parameter shown: The visit.
  /// - Returns: The moment felt, if one is.
  mutating func saw(_ shown: VisitShown?) -> HapticMoment? {
    let before = last
    last = shown
    guard let shown else {
      retried = false
      return nil
    }
    guard let before, before.serial == shown.serial else {
      retried = before.map { $0.ended && $0.choiceID == shown.choiceID } ?? false
      wasLetIn = shown.letIn
      return nil
    }
    let letInNow = shown.letIn && !wasLetIn
    wasLetIn = wasLetIn || shown.letIn
    if shown.switches > before.switches {
      return shown.chrome.chosen == .controlling ? .tookControl : .gaveBack
    }
    if letInNow, shown.scanned || retried {
      return .answered
    }
    let missed = shown.chrome.message?.unlock?.note
    if missed != nil, missed != before.chrome.message?.unlock?.note {
      return .unlockMissed
    }
    if shown.ended, !before.ended, !wasLetIn {
      return .notReached
    }
    return nil
  }
}
