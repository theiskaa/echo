/// What the card of the Mac opened last says when the Mac didn't answer, or isn't sharing, with Try Again in place of
/// Watch. Never a button that wakes or unlocks the Mac.
public enum HomeTroubleState: Equatable, Sendable {
  /// What to check on a Mac that didn't answer, a line each, under "Check these on Studio".
  case check(heading: String, [HomeCheckState])
  /// The one thing to do: "On Studio, turn on Share this Mac in Echo's menu, then try again."
  case tell(String)
}
