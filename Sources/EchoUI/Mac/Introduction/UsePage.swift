import SwiftUI

/// The middle of the introduction's Use page on the Mac: what this Mac is for, as one group of two choices, one under
/// the other. A click and all four arrows choose, so it has the keyboard's focus as the page comes.
struct UsePage: View {
  let shares: Bool
  let isEnabled: Bool
  let share: IntroductionLine
  let see: IntroductionLine
  /// What the two are asked under, which VoiceOver names the group by.
  let question: String
  let choose: (Bool) -> Void
  @FocusState private var hasKeys: Bool

  var body: some View {
    VStack(spacing: IntroductionLayout.choiceGap) {
      UseChoice(line: share, shares: true, isChosen: shares) { choose(true) }
      UseChoice(line: see, shares: false, isChosen: !shares) { choose(false) }
    }
    .disabled(!isEnabled)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(question)
    .focusable()
    .focused($hasKeys)
    // The one chosen has the accent's edge already.
    .focusEffectDisabled()
    .onKeyPress(keys: [.leftArrow, .upArrow]) { _ in pick(true) }
    .onKeyPress(keys: [.rightArrow, .downArrow]) { _ in pick(false) }
    .onAppear { hasKeys = true }
  }

  private func pick(_ shares: Bool) -> KeyPress.Result {
    if isEnabled {
      choose(shares)
    }
    return .handled
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      UsePage(
        shares: true,
        isEnabled: true,
        share: PreviewStates.introductionCards[0],
        see: PreviewStates.introductionCards[1],
        question: PreviewStates.introductionPage.title
      ) { _ in }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
