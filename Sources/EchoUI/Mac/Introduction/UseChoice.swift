import SwiftUI

/// One of the two things this Mac may be for, as a card that is a button: its picture where there is room, its words,
/// and a tick; the one chosen has the accent's edge.
struct UseChoice: View {
  let line: IntroductionLine
  let shares: Bool
  let isChosen: Bool
  /// The room the page's middle has, which says whether the picture stands over the words.
  let middle: IntroductionMiddle
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      VStack(spacing: 0) {
        if middle.isSplit && middle.showsPicture {
          UsePicture(shares: shares, half: middle.half)
        }
        words
      }
      .frame(width: middle.half)
      .frame(minHeight: middle.halfHeight, maxHeight: .infinity)
    }
    .buttonStyle(ChoiceCardStyle(isChosen: isChosen))
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var words: some View {
    VStack(alignment: .leading, spacing: IntroductionLayout.choiceDetailGap) {
      HStack(spacing: Spacing.m) {
        Text(line.title)
          .font(Typography.headline)
          .foregroundStyle(Colors.label)
        Spacer(minLength: 0)
        tick
      }
      Text(line.detail)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .multilineTextAlignment(.leading)
    .padding(IntroductionLayout.choiceWords)
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var tick: some View {
    ZStack {
      if isChosen {
        Circle()
          .fill(Color.accentColor)
        Image(systemName: "checkmark")
          .font(.system(size: IntroductionLayout.choiceTickMark, weight: .bold))
          .foregroundStyle(Colors.onAccent)
      } else {
        Circle()
          .strokeBorder(Colors.tertiaryLabel, lineWidth: IntroductionLayout.choiceTickRing)
      }
    }
    .frame(width: IntroductionLayout.choiceTick, height: IntroductionLayout.choiceTick)
    // No taller than the title's line, so the detail stands as near with it as without.
    .padding(.vertical, -IntroductionLayout.choiceDetailGap)
    .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("Chosen and not, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([true, false], id: \.self) { shares in
          UseChoice(
            line: PreviewStates.introductionCards[shares ? 0 : 1],
            shares: shares,
            isChosen: shares,
            middle: PreviewStates.introductionBox
          ) {}
        }
      }
      .fixedSize()
      .padding()
      .background(Colors.card)
    }
  }
#endif
