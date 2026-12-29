import SwiftUI

/// Stands a view across part of the keys row's width, over the cards or beside a fold (``KeyRowParting``).
struct AcrossRow: ViewModifier {
  /// The part of the row's width.
  let span: ClosedRange<CGFloat>
  /// The row's width.
  let width: CGFloat

  func body(content: Content) -> some View {
    content
      .padding(.leading, span.lowerBound)
      .padding(.trailing, width - span.upperBound)
  }
}
