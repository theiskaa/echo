import SwiftUI

/// A stretch across a room or down it, from one edge to the other.
extension ClosedRange<CGFloat> {
  /// From its one edge to the other.
  var length: CGFloat {
    upperBound - lowerBound
  }

  /// Half way along it.
  var middle: CGFloat {
    (lowerBound + upperBound) / 2
  }

  /// A stretch of a given length in the middle of this one.
  ///
  /// - Parameter length: Its length.
  /// - Returns: The stretch.
  func centred(_ length: CGFloat) -> ClosedRange<CGFloat> {
    (middle - length / 2)...(middle + length / 2)
  }
}
