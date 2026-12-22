import SwiftUI

/// Take Control's words after the pointer controlling shows, with the control shortcut beside them once a hardware
/// keyboard or pointer was used, where it fits: the shortcut gives way first, then the words shrink.
struct TakeControlLabel: View {
  let bar: WatchingBarState

  var body: some View {
    ViewThatFits(in: .horizontal) {
      if let keys = bar.keys {
        HStack(spacing: Spacing.s) {
          words
          Text(keys)
            .opacity(WatchingBarLayout.keysInk)
        }
      }
      words
      words
        .minimumScaleFactor(WatchingBarLayout.leastScale)
    }
    .font(Typography.pageButton)
    .lineLimit(1)
  }

  private var words: some View {
    Label(bar.take, systemImage: Self.symbol)
  }

  // The pointer, as the bar's button shows controlling.
  private static let symbol = "cursorarrow"
}

#if DEBUG
  #Preview("With the shortcut, and where it doesn't fit") {
    VStack(spacing: Spacing.l) {
      ForEach([PreviewStates.phoneWidth, 170], id: \.self) { width in
        TakeControlLabel(bar: PreviewStates.watchingBarKeys)
          .frame(width: width)
      }
    }
    .sampleOver(Colors.page)
  }
#endif
