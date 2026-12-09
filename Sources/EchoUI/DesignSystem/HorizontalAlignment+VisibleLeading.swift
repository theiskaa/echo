import SwiftUI

extension HorizontalAlignment {
  /// Where what a view shows starts: its leading edge, or inside it where that edge shows nothing, as with a button of
  /// red words whose capsule shows only while held. A row lines a control up under its words by it.
  static let visibleLeading = HorizontalAlignment(VisibleLeading.self)

  // A view's own leading edge, where nothing inside it says otherwise.
  private enum VisibleLeading: AlignmentID {
    static func defaultValue(in context: ViewDimensions) -> CGFloat {
      context[.leading]
    }
  }
}
