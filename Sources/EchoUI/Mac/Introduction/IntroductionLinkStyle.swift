import SwiftUI

/// Quiet words in the middle of an introduction page that are a button: in the accent, with no face, and a little
/// smaller while they are held.
struct IntroductionLinkStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .foregroundStyle(Colors.introductionLink)
      .contentShape(.rect)
      .modifier(HeldScale(isHeld: configuration.isPressed))
  }
}
