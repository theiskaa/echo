import SwiftUI

/// One of the two things this Mac may be for, as a card that is a button: its symbol, its words and a tick; the one
/// chosen has the accent's edge. Beside the other its symbol stands over its words, in the middle of a whole half; in
/// a narrow window it stands before them, in a row.
struct UseChoice: View {
  let line: IntroductionLine
  let shares: Bool
  let isChosen: Bool
  /// The room the page's middle has, which says whether the two stand beside each other.
  let middle: IntroductionMiddle
  let choose: () -> Void

  var body: some View {
    Button(action: choose) {
      layout {
        Tile(
          symbol: shares ? "macbook.and.iphone" : "eye",
          side: tile,
          iconSize: tile * IntroductionLayout.choiceTileIcon,
          shape: .square,
          corner: tile * IntroductionLayout.choiceTileCorner
        )
        words
      }
      .padding(IntroductionLayout.choiceInset)
      .frame(width: middle.half, alignment: alignment)
      .frame(minHeight: middle.halfHeight, maxHeight: .infinity, alignment: alignment)
      .overlay(alignment: .topTrailing) {
        tick
          .frame(height: IntroductionLayout.permissionTile)
          .padding(IntroductionLayout.choiceInset)
      }
    }
    .buttonStyle(ChoiceCardStyle(isChosen: isChosen))
    .accessibilityAddTraits(isChosen ? .isSelected : [])
  }

  private var layout: AnyLayout {
    middle.isSplit
      ? AnyLayout(VStackLayout(spacing: Spacing.l))
      : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.m))
  }

  private var alignment: Alignment {
    middle.isSplit ? .center : .topLeading
  }

  private var tile: CGFloat {
    middle.isSplit ? IntroductionLayout.choiceTile : IntroductionLayout.permissionTile
  }

  private var words: some View {
    VStack(alignment: middle.isSplit ? .center : .leading, spacing: IntroductionLayout.choiceDetailGap) {
      Text(line.title)
        .font(Typography.headline)
        .foregroundStyle(Colors.label)
      Text(line.detail)
        .font(Typography.small)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .multilineTextAlignment(middle.isSplit ? .center : .leading)
    // Clear of the tick, where the words stand in its row.
    .padding(.trailing, middle.isSplit ? 0 : IntroductionLayout.choiceTickRoom)
    .frame(maxWidth: .infinity, alignment: middle.isSplit ? .center : .leading)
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
