import EchoFront

/// What picking a row does while a visit is open: picking its own Mac changes nothing; another Mac, or "Pair…", is
/// asked about once the Mac open let this one in, and before that the attempt gives way quietly; once a visit has
/// ended, the row is simply chosen.
enum SwitchChoice: Equatable {
  /// Choose the row.
  case choose
  /// End the visit still connecting, then choose the row.
  case leaveAndChoose
  /// Ask before leaving the Mac open for the row picked.
  case ask
  /// Nothing changes.
  case stay

  /// What picking a row does.
  ///
  /// - Parameters:
  ///   - isVisited: Whether it is the row of the Mac the visit is to.
  ///   - visit: The visit open, if any.
  /// - Returns: What it does.
  static func of(isVisited: Bool, visit: VisitShown?) -> SwitchChoice {
    guard let visit, !visit.ended else {
      return .choose
    }
    if isVisited {
      return .stay
    }
    return visit.letIn ? .ask : .leaveAndChoose
  }
}
