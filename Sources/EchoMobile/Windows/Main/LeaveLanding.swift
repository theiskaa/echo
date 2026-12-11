/// Where leaving a visit lands while the window is one column wide, and where a visit began, which are the same three
/// places. A visit the Mac let in ends on the home, where its Mac is a row again. One left before that, cancelled
/// while it connects or pairs or closed on an ending, goes back to where it was opened: the home for a row, the page
/// for adding a Mac for a pairing begun there, the Mac's page for Open on it. With nothing paired the home would say
/// only that there are no Macs, so the page for adding one shows in its place. Pure.
nonisolated enum LeaveLanding: Equatable {
  /// The home.
  case home
  /// The page for adding a Mac.
  case add
  /// The Mac's page.
  case page

  /// Where leaving a visit lands.
  ///
  /// - Parameters:
  ///   - letIn: Whether the visit's Mac let this device in at any time.
  ///   - began: Where the visit was opened.
  ///   - anyPaired: Whether this device is paired with a Mac.
  /// - Returns: Where it lands.
  static func of(letIn: Bool, began: LeaveLanding, anyPaired: Bool) -> LeaveLanding {
    let landing = letIn ? .home : began
    return landing == .home && !anyPaired ? .add : landing
  }
}
