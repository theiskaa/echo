import SwiftUI

/// The accent dot at a key's top trailing corner, while it shows: on More, while a modifier of the person's keys out of
/// sight is latched (``KeyRowState/marksMore``), and on a scrolling middle's last pin, while more are latched than pin
/// (``KeyRowPins``). The key reads its own state, so the dot isn't read.
struct KeyRowDot: ViewModifier {
  /// Whether it shows.
  let shows: Bool

  func body(content: Content) -> some View {
    content
      .overlay(alignment: .topTrailing) {
        if shows {
          Circle()
            .fill(Color.accentColor)
            .frame(width: KeyRowLayout.moreDot, height: KeyRowLayout.moreDot)
            .padding(KeyRowLayout.moreDotInset)
            .accessibilityHidden(true)
        }
      }
  }
}
