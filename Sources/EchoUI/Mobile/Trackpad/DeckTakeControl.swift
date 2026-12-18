import SwiftUI

/// What the trackpad under the picture holds in its middle while the person watches a Mac they may control: Take
/// Control, the watching bar's own button, and under it, quietly, that touches stay here. The pad stands where it will
/// once control begins, so taking control only fades this out and the pad takes fingers in place; giving control back
/// fades it in again. Only Take Control takes a touch. While the link is tried again Take Control fades out in place,
/// as it can't take control meanwhile.
struct DeckTakeControl: View {
  let bar: WatchingBarState
  let take: () -> Void

  var body: some View {
    VStack(spacing: WatchingBarLayout.deckGap) {
      Button(action: take) {
        label
          .font(Typography.pageButton)
          .lineLimit(1)
          .minimumScaleFactor(WatchingBarLayout.leastScale)
      }
      .buttonStyle(.capsule(.primary, .large))
      .opacity(bar.reconnecting ? 0 : 1)
      .disabled(bar.reconnecting)
      .accessibilityHidden(bar.reconnecting)
      HStack(spacing: WatchingBarLayout.gap) {
        Image(systemName: Self.symbol)
          .accessibilityHidden(true)
        Text(bar.note)
          .lineLimit(1)
          .minimumScaleFactor(WatchingBarLayout.leastScale)
      }
      .font(Typography.small)
      .foregroundStyle(.secondary)
      .accessibilityElement(children: .combine)
    }
    .padding(WatchingBarLayout.inset)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: bar.reconnecting)
  }

  // Take Control's words, with the control shortcut beside them once a hardware keyboard or pointer was used.
  private var label: some View {
    HStack(spacing: Spacing.s) {
      Label(bar.take, systemImage: Self.takeSymbol)
      if let keys = bar.keys {
        Text(keys)
          .foregroundStyle(Palette.onAccent.opacity(WatchingBarLayout.keysInk))
      }
    }
  }

  // The eye, as the bar shows watching.
  private static let symbol = "eye"
  // The pointer, as Take Control shows controlling.
  private static let takeSymbol = "cursorarrow"
}

#if DEBUG
  #Preview("On a phone's pad, light and dark") {
    LightAndDark {
      DeckTakeControl(bar: PreviewStates.watchingBar) {}
        .frame(width: 377, height: 260)
        .background(PreviewStates.wallpaper)
    }
  }
#endif
