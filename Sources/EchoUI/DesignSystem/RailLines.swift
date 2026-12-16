import SwiftUI

/// How the lines of the rail's keys' card stand in the rail's room
/// (``KeyRowFit/rail(height:key:lines:pinned:tools:)``): how tall each is, and, where they don't all fit, how many of
/// those above More's line show at once as they scroll.
struct RailLines: Equatable {
  /// A line's height, every line's the same.
  var line: CGFloat
  /// How many of the lines above More's show at once where they scroll, each whole; nil where every line shows.
  var shown: Int?

  /// The first line in view as a page is swapped in: where it last rested, but never so far down that lines with no
  /// key of its own fill the view; at the top where every line shows, or the first time.
  ///
  /// - Parameters:
  ///   - rested: The first line in view as the page was last swapped out, if it was.
  ///   - filled: How many lines from the top hold a key of the page (``RailKeys/Cards/filled(swapped:)``).
  /// - Returns: The line.
  func start(after rested: Int?, filled: Int) -> Int {
    guard let shown else {
      return .zero
    }
    return min(rested ?? .zero, max(filled - shown, .zero))
  }
}
