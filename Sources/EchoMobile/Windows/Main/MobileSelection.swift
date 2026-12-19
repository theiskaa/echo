/// What choosing a Mac in the list does. Another Mac's page shows, with or without a visit under way: a visit to
/// another Mac goes on behind it, and only that page's Open lets it go. The Mac being visited shows its picture again,
/// the list going back from over it. Pure.
nonisolated enum MobileSelection: Equatable {
  /// Its page shows.
  case page
  /// The visit to it shows again, the list put away.
  case picture

  /// What choosing the Mac known by `choiceID` does.
  ///
  /// - Parameters:
  ///   - choiceID: The Mac chosen.
  ///   - visiting: The Mac of the visit under way, shown and not ended; nil with none.
  /// - Returns: What it does.
  static func of(_ choiceID: String, visiting: String?) -> MobileSelection {
    visiting == choiceID ? .picture : .page
  }
}
