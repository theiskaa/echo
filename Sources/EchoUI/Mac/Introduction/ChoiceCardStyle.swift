import SwiftUI

/// A row of its own that is a choice: a plain card, or for the one chosen a card tinted and edged with the accent, the
/// two fading across each other; a little smaller while it is held.
struct ChoiceCardStyle: ButtonStyle {
  let isChosen: Bool
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .background(Colors.accentSoft.opacity(isChosen ? 1 : 0), in: card)
      .background(Colors.introductionCard, in: card)
      .overlay {
        card
          .strokeBorder(Color.accentColor, lineWidth: IntroductionLayout.choiceEdge)
          .opacity(isChosen ? 1 : 0)
      }
      .animation(Motion.introductionFade, value: isChosen)
      .contentShape(card)
      #if os(macOS)
        .contentShape(.focusEffect, card)
      #endif
      .opacity(isEnabled ? 1 : ControlLayout.disabled)
      .animation(Motion.introductionFade, value: isEnabled)
      .modifier(HeldScale(isHeld: configuration.isPressed))
  }

  private var card: RoundedRectangle {
    RoundedRectangle(cornerRadius: IntroductionLayout.cardCorner, style: .continuous)
  }
}
