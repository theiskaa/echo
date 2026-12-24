import SwiftUI

extension Text {
  /// A code to compare, its digits apart, with nothing after the last: tracking alone leaves as much room there as
  /// between them, which put them right of the middle of their box.
  ///
  /// - Parameters:
  ///   - code: The code.
  ///   - spacing: How far apart its digits stand.
  init(code: String, spacing: CGFloat) {
    self = Text("\(Text(code.dropLast()).tracking(spacing))\(Text(code.suffix(1)))")
  }
}
