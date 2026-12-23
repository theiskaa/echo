import SwiftUI

/// Where every part of an introduction page stands in its room, worked out from how tall each part is
/// (``IntroductionRoom/places(for:)``).
struct IntroductionPlaces: Equatable, Sendable {
  /// The mark's square, whether or not it shows there now; nil where there is no room for it.
  var mark: CGRect?
  var title: CGRect
  var line: CGRect
  /// The room for the middle, whose top is where it starts: what is shorter leaves the rest of it empty, and what is
  /// taller scrolls in it.
  var middle: CGRect
  var foot: CGRect
  /// The least height the page needs to show like this, with some of its middle to scroll. In a lower room it scrolls
  /// as a whole.
  var least: CGFloat
}
