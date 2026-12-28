import SwiftUI

/// What the trackpad holds in its middle while the person watches a Mac they may control: that their touches stay here,
/// where their fingers would go. Take Control stands under it in the keys row's place (``WatchingBar``), or over the
/// words here where no keys row shows, as with a hardware keyboard, so taking control moves nothing (``KeySlotRule``).
/// The words shrink before they are cut, and grow no larger than the keys do. VoiceOver says them as Take Control's
/// hint.
struct WatchedPad: View {
  let bar: WatchingBarState
  /// Starts controlling the Mac; nil while Take Control stands in the keys row's place.
  let take: (() -> Void)?

  var body: some View {
    VStack(spacing: WatchingBarLayout.deckGap) {
      if let take {
        Button(action: take) {
          TakeControlLabel(bar: bar)
        }
        .buttonStyle(.capsule(.primary, .large))
        .disabled(bar.reconnecting)
        .accessibilityHint(bar.note)
      }
      Text(bar.note)
        .font(Typography.small)
        .foregroundStyle(Colors.secondaryLabel)
        .lineLimit(1)
        .minimumScaleFactor(WatchingBarLayout.leastScale)
        .accessibilityHidden(true)
    }
    .padding(WatchingBarLayout.deckInset)
    .dynamicTypeSize(...KeyRowLayout.largestText)
  }
}

#if DEBUG
  #Preview("On a phone's pad, with Take Control under it and on it, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ForEach([false, true], id: \.self) { takes in
          WatchedPad(bar: PreviewStates.watchingBar, take: takes ? {} : nil)
            .frame(width: PreviewStates.phoneWidth, height: TouchLayout.deck)
            .background(PadFace())
        }
      }
      .padding()
      .background(Colors.page)
    }
  }
#endif
