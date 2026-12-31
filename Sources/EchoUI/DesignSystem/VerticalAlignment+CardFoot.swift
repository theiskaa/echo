import SwiftUI

extension VerticalAlignment {
  private enum CardFoot: AlignmentID {
    static func defaultValue(in place: ViewDimensions) -> CGFloat {
      place[.bottom]
    }
  }

  /// The foot of what shows at a side of full screen, where the keys' card there leaves room under it for the longer of
  /// its pages (``ThumbPlace``); its own foot elsewhere.
  static let cardFoot = VerticalAlignment(CardFoot.self)
}
