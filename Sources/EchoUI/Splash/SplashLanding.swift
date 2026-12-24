import SwiftUI

/// A disc the page draws itself, which the splash's may come to rest on and become.
struct SplashLanding: Equatable {
  /// What the disc is, which decides its colour and which of several is taken.
  enum Kind {
    /// The disc of Echo's mark, in the label colour.
    case label
    /// The green dot of a Mac that is live.
    case live
  }

  let kind: Kind
  /// Where the disc is, in the window.
  var disc: CGRect

  /// The disc's colour inside the splash's ring: the label colour, which a live Mac's dot turns from to its green.
  ///
  /// - Parameter ink: How much of its own colour it has, from 0 to 1.
  /// - Returns: The colour.
  func color(ink: Double) -> Color {
    switch kind {
    case .label:
      Colors.splashLabel
    case .live:
      Colors.splashLabel.mix(with: Colors.live, by: ink, in: .perceptual)
    }
  }
}
