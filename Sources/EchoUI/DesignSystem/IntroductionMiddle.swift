import SwiftUI

/// The room a page of the introduction gives its middle, which draws itself by it alone.
struct IntroductionMiddle: Equatable, Sendable {
  /// How wide the middle is.
  let width: CGFloat
  /// Whether there is room for its picture: without it, it draws its words and controls alone.
  let showsPicture: Bool
  /// Whether it stands beside the page's words, as on a phone on its side; else under them.
  let isBeside: Bool
}
