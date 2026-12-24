import SwiftUI

/// The middle of the introduction's Use page on the Mac: what this Mac is for, as one group of two choices, one under
/// the other. A click and all four arrows choose, so it has the keyboard's focus as the page comes.
struct UsePage: View {
  let shares: Bool
  let isEnabled: Bool
  let share: MacUseState
  let see: MacUseState
  /// What the two are asked under, which VoiceOver names the group by.
  let question: String
  let choose: (Bool) -> Void
  @FocusState private var hasKeys: Bool

  var body: some View {
    VStack(spacing: IntroductionLayout.choiceGap) {
      UseChoice(use: share, isChosen: shares) { choose(true) }
      UseChoice(use: see, isChosen: !shares) { choose(false) }
    }
    .disabled(!isEnabled)
    // Off for the group alone, whose chosen one has the accent's edge already: a choice Tab reaches shows its ring.
    .environment(\.isFocusEffectEnabled, true)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(question)
    .focusable()
    .focused($hasKeys)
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
        share: PreviewStates.introductionUses[0],
        see: PreviewStates.introductionUses[1],
        question: PreviewStates.introductionPage.title
      ) { _ in }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
