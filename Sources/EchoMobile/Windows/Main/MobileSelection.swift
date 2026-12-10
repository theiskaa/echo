/// What choosing a Mac in the list does. With no visit under way, its page shows, as ever. While a visit to another Mac
/// is under way, that visit gives way, letting go of everything first, and the Mac chosen opens, as picking another
/// Mac does on the Mac. The Mac being visited shows its picture again, the list going back from over it. Pure.
nonisolated enum MobileSelection: Equatable {
  /// Its page shows.
  case page
  /// The visit to it shows again, the list put away.
  case picture
  /// It opens, the visit under way giving way.
  case open

  /// What choosing the Mac known by `choiceID` does.
  ///
  /// - Parameters:
  ///   - choiceID: The Mac chosen.
  ///   - visiting: The Mac of the visit under way, shown and not ended; nil with none.
  /// - Returns: What it does.
  static func of(_ choiceID: String, visiting: String?) -> MobileSelection {
    guard let visiting else {
      return .page
    }
    return visiting == choiceID ? .picture : .open
  }
}
