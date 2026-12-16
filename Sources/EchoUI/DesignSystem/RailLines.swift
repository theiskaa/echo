import SwiftUI

/// How the lines of the rail's keys' card stand in the rail's room
/// (``KeyRowFit/rail(height:key:lines:pinned:tools:)``): how tall each is, and, where they don't all fit, how many of
/// those above More's line show at once as they scroll.
struct RailLines: Equatable {
  /// A line's height, every line's the same.
  var line: CGFloat
  /// How many of the lines above More's show at once where they scroll, each whole; nil where every line shows.
  var shown: Int?
}
