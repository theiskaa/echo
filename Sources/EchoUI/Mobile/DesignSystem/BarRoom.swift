import SwiftUI

/// The room a visit's bar has for its words: the page's width, and where the bar's end is reserved, as by a Duo's
/// clock, which the bar's buttons stand clear of until it hides. Pure.
struct BarRoom: Equatable {
  /// The page's width, which the bar has.
  let width: CGFloat
  /// Where the place the display reserves at the bar's end starts, in whole points; nil with none.
  let end: CGFloat?

  /// The width the bar's buttons and words have, up to what is reserved at its end.
  var clear: CGFloat {
    end ?? width
  }

  /// Works the room out.
  ///
  /// - Parameters:
  ///   - width: The page's width.
  ///   - reserved: The places the display reserves on the page, in its space: only one that touches its top trailing
  ///     corner counts, never a fold, a camera's place in the middle, or one that moves as a page slides.
  init(width: CGFloat, reserved: [CGRect]) {
    self.width = width
    end =
      reserved
      .first { $0.minY <= .zero && $0.minX > .zero && abs($0.maxX - width) < 1 }
      .map { $0.minX.rounded() }
  }
}
