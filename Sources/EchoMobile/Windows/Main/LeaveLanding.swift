/// Where leaving a visit lands while the window is one column wide, and where a visit began, which are the same two
/// places. A visit the Mac let in ends on the home, where its Mac is a row again. One left before that, cancelled
/// while it connects or pairs or closed on an ending, goes back to where it was opened: the home for a row and for a
/// Mac added in the sheet for adding one, which stood over the home, and the Mac's page for Open on it. Pure.
nonisolated enum LeaveLanding: Equatable {
  /// The home.
  case home
  /// The Mac's page.
  case page

  /// Where leaving a visit lands.
  ///
  /// - Parameters:
  ///   - letIn: Whether the visit's Mac let this device in at any time.
  ///   - began: Where the visit was opened.
  /// - Returns: Where it lands.
  static func of(letIn: Bool, began: LeaveLanding) -> LeaveLanding {
    letIn ? .home : began
  }
}
