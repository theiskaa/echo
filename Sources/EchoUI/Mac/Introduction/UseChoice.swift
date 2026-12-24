import SwiftUI

/// One of the two things this Mac may be for, as a row that is a button: its symbol, its words and a tick, all of which
/// fade to the accent together as it is chosen.
struct UseChoice: View {
  let use: MacUseState
  let isChosen: Bool
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      IntroductionRow(
        symbol: use.symbol,
        tile: tile,
        title: use.line.title,
        detail: use.line.detail
      ) {
        tick
      }
    }
    .buttonStyle(ChoiceCardStyle(isChosen: isChosen))
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var tile: IntroductionTile.Look {
    isChosen ? .accent : .plain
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
          UseChoice(use: PreviewStates.introductionUses[shares ? 0 : 1], isChosen: shares == chosen) {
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
