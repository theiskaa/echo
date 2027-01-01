import SwiftUI

/// Take Control at the thumb on a rail beside the picture of a Mac the person watches, and at a side of one in full
/// screen: round, with its words under it, faded out in place while the link is tried again.
struct RailTake: View {
  let state: WatchingBarState
  /// How wide its circle is.
  let side: CGFloat
  let send: (MobileEvent) -> Void

  var body: some View {
    VStack(spacing: WatchingBarLayout.railGap) {
      Button {
        send(.main(.viewer(.control)))
      } label: {
        Image(systemName: Self.symbol)
          .font(Typography.pageButton)
          .symbolEffect(.bounce, value: state.pulse)
      }
      .buttonStyle(.circle(.primary, .large, side: side))
      .accessibilityLabel(state.take)
      .accessibilityHint(state.note)
      Text(state.take)
        .font(Typography.railWords)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(WatchingBarLayout.leastScale)
        .padding(.horizontal, WatchingBarLayout.railWordsInset)
        .accessibilityHidden(true)
    }
    .frame(maxWidth: .infinity)
    .opacity(state.reconnecting ? 0 : 1)
    .disabled(state.reconnecting)
    .accessibilityHidden(while: state.reconnecting)
    .dynamicTypeSize(...RailLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: state.reconnecting)
  }

  private static let symbol = "cursorarrow"
}

#if DEBUG
  #Preview("At a rail's foot, light and dark") {
    LightAndDark {
      RailTake(
        state: PreviewStates.watchingBar,
        side: RailLayout.width(key: KeyRowLayout.key)
      ) { _ in }
      .frame(width: RailLayout.width(key: KeyRowLayout.key))
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
