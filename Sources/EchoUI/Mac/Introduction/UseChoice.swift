import SwiftUI

/// One of the two things this Mac may be for, as a row that is a button: its symbol, its words and a tick, all of which
/// fade to the accent together as it is chosen.
struct UseChoice: View {
  let line: IntroductionLine
  let shares: Bool
  let isChosen: Bool
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      IntroductionRow(
        symbol: shares ? "macbook.and.iphone" : "eye",
        tile: isChosen ? .accent : .plain,
        title: line.title,
        detail: line.detail
      ) {
        tick
      }
    }
    .buttonStyle(ChoiceCardStyle(isChosen: isChosen))
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var tick: some View {
    ZStack {
      Circle()
        .strokeBorder(Colors.tertiaryLabel, lineWidth: IntroductionLayout.choiceTickRing)
        .opacity(isChosen ? 0 : 1)
      Circle()
        .fill(Color.accentColor)
        .overlay {
          Image(systemName: "checkmark")
            .font(.system(size: IntroductionLayout.choiceTickMark, weight: .bold))
            .foregroundStyle(Colors.onAccent)
        }
        .opacity(isChosen ? 1 : 0)
    }
    .frame(width: IntroductionLayout.choiceTick, height: IntroductionLayout.choiceTick)
    .animation(Motion.introductionFade, value: isChosen)
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Click to choose, light and dark") {
    @Previewable @State var chosen = true
    LightAndDark {
      VStack(spacing: IntroductionLayout.choiceGap) {
        ForEach([true, false], id: \.self) { shares in
          UseChoice(line: PreviewStates.introductionCards[shares ? 0 : 1], shares: shares, isChosen: shares == chosen) {
            chosen = shares
          }
        }
      }
      .frame(width: PreviewStates.introductionBox.width)
      .padding()
      .background(Colors.page)
    }
  }
#endif
