import SwiftUI

/// A button on its own glass capsule in the card's header, such as Disconnect: the whole capsule takes the click and
/// the keyboard's focus ring, on interactive glass, and its words are never cut.
struct HeaderCapsuleStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(Typography.callout)
      .fixedSize()
      .padding(.horizontal, ViewerLayout.capsulePadding)
      .frame(height: ViewerLayout.control)
      .contentShape(Capsule())
      #if os(macOS)
        .contentShape(.focusEffect, Capsule())
      #endif
      .glassEffect(.regular.interactive(), in: .capsule)
  }
}
