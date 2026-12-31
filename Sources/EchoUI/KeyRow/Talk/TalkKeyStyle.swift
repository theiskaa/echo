import SwiftUI

/// One of a talk's three keys as a button (``TalkKeys``): on a round fill in the accent while it is the one lit, and in
/// a pressed key's while a finger presses it. The lit face fades in whole over the plain one, as a symbol alone takes
/// its new colour at once, before its fill is there to be seen against.
struct TalkKeyStyle: ButtonStyle {
  /// Whether it is the one that types the words, or the one the person chose.
  let lit: Bool
  /// The fill across.
  let highlight: CGFloat

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .keyRowFill(latch: nil, pressed: configuration.isPressed, circle: highlight)
      .overlay {
        configuration.label
          .keyRowFill(latch: .locked, pressed: false, circle: highlight)
          .opacity(lit ? 1 : 0)
          .accessibilityHidden(true)
      }
  }
}
