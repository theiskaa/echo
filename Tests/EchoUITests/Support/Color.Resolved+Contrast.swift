import SwiftUI

extension Color.Resolved {
  /// The colour's relative luminance.
  var luminance: Double {
    0.2126 * Double(linearRed) + 0.7152 * Double(linearGreen) + 0.0722 * Double(linearBlue)
  }

  /// The contrast between two colours, the lighter over the darker.
  ///
  /// - Parameter other: The other colour.
  /// - Returns: The contrast, from 1 up to 21.
  func contrast(with other: Color.Resolved) -> Double {
    (max(luminance, other.luminance) + 0.05) / (min(luminance, other.luminance) + 0.05)
  }
}
