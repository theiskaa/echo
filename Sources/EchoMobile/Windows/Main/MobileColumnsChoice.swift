import EchoUI

/// What the system's sidebar button, or the system laying the two out, last made of the list of Macs and the page
/// while the window has room for both, with whether a picture showed then. A picture has the whole window, so the list
/// is away while one shows and beside the page while none does; what was made holds until a picture comes or goes:
/// the list brought back over a picture stays while that picture shows, and the list put away beside a page stays
/// away while no picture shows.
nonisolated struct MobileColumnsChoice: Equatable {
  /// What was made of the two.
  var made = MobileColumns.both
  /// Whether a picture showed when it was made.
  var overPicture = false

  /// What shows of the two.
  ///
  /// - Parameter showsPicture: Whether a picture shows now.
  /// - Returns: The list and the page, or the page alone.
  func columns(showsPicture: Bool) -> MobileColumns {
    if overPicture == showsPicture {
      return made
    }
    return showsPicture ? .page : .both
  }
}
