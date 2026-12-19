import EchoViewer

/// Whether Bring What … Copied says nothing new was copied on the Mac: once the Mac says the let go the person asked
/// for sent nothing, or its answer could no longer come, when no copy or offer came since the palette opened, and no
/// offer or fetch shows in the files card. Until then a line says the Mac is asked. Pure.
package enum NothingNewRule {
  /// How long after the let go it waits for a Mac that never says nothing went, as one from before: as long as an
  /// offer is taken after a let go, as a large folder's walk there can take seconds before its offer comes
  /// (``BringRule/within``).
  package static let wait = BringRule.within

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
