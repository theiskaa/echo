import SwiftUI

/// What the trackpad holds in its middle while the person watches a Mac they may control: that it is their trackpad,
/// and that they take control to use it. Take Control stands under it in the keys row's place (``WatchingBar``), or
/// over the words here where no keys row shows, as with a hardware keyboard, so taking control moves nothing
/// (``KeySlotRule``); with it here, it says the rest. Where the pad is too low for all of it, the symbol goes first,
/// then the line. The words shrink before they are cut, and grow no larger than the keys do. VoiceOver hears of it with
/// Take Control.
struct WatchedPad: View {
  let bar: WatchingBarState
  /// Starts controlling the Mac; nil while Take Control stands in the keys row's place.
  let take: (() -> Void)?

  var body: some View {
    Group {
      if let take {
        VStack(spacing: WatchingBarLayout.deckGap) {
          Button(action: take) {
            TakeControlLabel(bar: bar)
          }
          .buttonStyle(.capsule(.primary, .large))
          .disabled(bar.reconnecting)
          .accessibilityHint(bar.note)
          small(bar.padTitle)
        }
      } else {
        ViewThatFits(in: .vertical) {
          VStack(spacing: WatchingBarLayout.deckTileGap) {
            Tile(
              symbol: Self.symbol,
              side: WatchingBarLayout.deckTile,
              iconSize: WatchingBarLayout.deckTileIcon,
              shape: .square,
              corner: WatchingBarLayout.deckTileCorner,
              foreground: Colors.secondaryLabel
            )
            words
          }
          .padding(.vertical, WatchingBarLayout.deckTileGap)
          words
          title
        }
      }
    }
    .padding(WatchingBarLayout.deckInset)
    .dynamicTypeSize(...KeyRowLayout.largestText)
  }

  private var words: some View {
    VStack(spacing: WatchingBarLayout.deckLineGap) {
      title
      small(bar.padLine)
    }
  }

  private var title: some View {
    Text(bar.padTitle)
      .font(Typography.headline)
      .foregroundStyle(Colors.label)
      .lineLimit(1)
      .minimumScaleFactor(WatchingBarLayout.leastScale)
      .accessibilityHidden(true)
  }

  private func small(_ words: String) -> some View {
    Text(words)
      .font(Typography.small)
      .foregroundStyle(Colors.secondaryLabel)
      .lineLimit(1)
      .minimumScaleFactor(WatchingBarLayout.leastScale)
      .accessibilityHidden(true)
  }

  private static let symbol = "rectangle.and.hand.point.up.left"
}

#if DEBUG
  #Preview("On a phone's pad, with Take Control under it and on it, and on lower pads, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([false, true], id: \.self) { takes in
          WatchedPad(bar: PreviewStates.watchingBar, take: takes ? {} : nil)
            .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
            .background(PadFace())
        }
        ForEach([PadStatsLayout.wordsRoom, PadStatsLayout.wordsRoom / 2], id: \.self) { height in
          WatchedPad(bar: PreviewStates.watchingBar, take: nil)
            .frame(width: PreviewStates.phoneWidth, height: height)
            .background(PadFace())
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
