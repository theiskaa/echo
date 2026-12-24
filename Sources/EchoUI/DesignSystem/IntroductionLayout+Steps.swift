import SwiftUI

/// The marks that say which step a page is, at the foot of the Mac's window (``IntroductionStepMarks``).
extension IntroductionLayout {
  /// From the window's foot to the marks' top.
  static let stepsFoot: CGFloat = 34
  /// A mark's height, which is a small one's width too, the present one's width, and what is between two.
  static let step: CGFloat = 6
  static let stepWide: CGFloat = 20
  static let stepGap: CGFloat = 6

  /// Where a mark starts across the row: the ones after the present one make room for it.
  ///
  /// - Parameters:
  ///   - place: Which mark, from 0.
  ///   - present: The present one, from 0.
  /// - Returns: Its leading edge.
  static func stepStart(_ place: Int, present: Int) -> CGFloat {
    CGFloat(place) * (step + stepGap) + (place > present ? stepWide - step : 0)
  }

  /// How wide the row is, whichever is the present one.
  ///
  /// - Parameter count: How many marks it has.
  /// - Returns: Its width.
  static func stepsWidth(_ count: Int) -> CGFloat {
    stepStart(count - 1, present: count - 1) + stepWide
  }
}
