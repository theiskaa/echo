/// Whether Bring What … Copied says nothing new was copied on the Mac: a moment after the let go the person asked for,
/// when no copy or offer came since the palette opened, and no offer or fetch shows in the files card. Pure.
package enum NothingNewRule {
  /// How long after the let go it waits: a copy made there arrives within half a second, and an offer of a few files
  /// within a second or so.
  package static let wait = Duration.seconds(2)

  /// Whether it says so.
  ///
  /// - Parameters:
  ///   - heard: How many copies and offers came since the palette opened.
  ///   - fetchShows: Whether the files card shows an offer or a fetch.
  /// - Returns: Whether nothing new was copied.
  package static func says(heard: Int, fetchShows: Bool) -> Bool {
    heard == .zero && !fetchShows
  }
}
