import SwiftUI

/// Take Control's words after the pointer controlling shows, with the control shortcut beside them once a hardware
/// keyboard or pointer was used, where it fits: the shortcut gives way first, then the words shrink. The pointer
/// bounces as the person tries to use the picture while only watching.
struct TakeControlLabel: View {
  let bar: WatchingBarState

  var body: some View {
    ViewThatFits(in: .horizontal) {
      // The words stay the same view as the shortcut comes or goes: the first key or tap brings both that and a bounce,
      // which a new view never shows.
      HStack(spacing: Spacing.s) {
        words
        if let keys = bar.keys {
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
      .symbolEffect(.bounce, value: bar.pulse)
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
