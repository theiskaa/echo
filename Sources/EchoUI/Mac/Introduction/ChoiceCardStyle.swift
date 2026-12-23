import SwiftUI

/// A card that is a choice: on a group's ground, with a hairline edge or the accent's where it is the one chosen, and a
/// little smaller while it is held.
struct ChoiceCardStyle: ButtonStyle {
  let isChosen: Bool
  @Environment(\.isEnabled) private var isEnabled
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .background(Colors.introductionCard)
      .clipShape(card)
      .overlay {
        card
          .strokeBorder(
            isChosen ? Color.accentColor : Colors.groupStroke,
            lineWidth: isChosen ? IntroductionLayout.choiceEdge : ControlLayout.hairline
          )
      }
      .contentShape(card)
      #if os(macOS)
        .contentShape(.focusEffect, card)
      #endif
      .opacity(isEnabled ? 1 : ControlLayout.disabled)
      .scaleEffect(configuration.isPressed && !reduceMotion ? IntroductionLayout.choicePressed : 1)
      .animation(Motion.pressRelease, value: configuration.isPressed)
      .animation(Motion.strong(Motion.crossFade), value: isEnabled)
  }

  private var card: RoundedRectangle {
    RoundedRectangle(cornerRadius: IntroductionLayout.cardCorner, style: .continuous)
  }
}
