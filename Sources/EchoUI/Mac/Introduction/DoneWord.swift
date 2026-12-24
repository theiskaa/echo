import SwiftUI

/// That a row of the introduction is done, at its end: a small tick and a word, as "Allowed" or "Paired".
struct DoneWord: View {
  let text: String

  var body: some View {
    HStack(spacing: IntroductionLayout.doneGap) {
      Image(systemName: "checkmark")
        .font(.system(size: IntroductionLayout.doneTick, weight: .bold))
        .accessibilityHidden(true)
      Text(text)
        .font(Typography.headline)
    }
    .foregroundStyle(Colors.introductionDoneWord)
    .fixedSize()
  }
}

#if DEBUG
  #Preview("Light and dark") {
    LightAndDark {
      DoneWord(text: PreviewStates.introductionDevices.paired)
        .padding()
        .background(Colors.page)
    }
  }
#endif
