import SwiftUI

/// What a person who watches a Mac they may control has at the thumb on a rail beside its picture, and at the sides of
/// one in full screen: Actions, as on the keys row, and under it Take Control, round, with its words under it, faded
/// out in place while the link is tried again.
struct RailWatching: View {
  let state: WatchingBarState
  /// How wide each of its circles is.
  let side: CGFloat
  let send: (MobileEvent) -> Void

  var body: some View {
    VStack(spacing: RailLayout.spacing) {
      Button {
        send(.openPalette)
      } label: {
        KeyRowGlyph(face: .symbol(KeyRowSymbols.palette))
      }
      .buttonStyle(.circle(.secondary, .large, side: side))
      .named(state.actions)
      .accessibilityShowsLargeContentViewer {
        Label(state.actions, systemImage: KeyRowSymbols.palette)
      }
      take
    }
    .frame(maxWidth: .infinity)
    .dynamicTypeSize(...RailLayout.largestText)
    .animation(Motion.strong(Motion.crossFade), value: state.reconnecting)
  }

  private var take: some View {
    VStack(spacing: WatchingBarLayout.railGap) {
      Button {
        send(.main(.viewer(.control)))
      } label: {
        Image(systemName: Self.takeSymbol)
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
    .opacity(state.reconnecting ? 0 : 1)
    .disabled(state.reconnecting)
    .accessibilityHidden(while: state.reconnecting)
  }

  private static let takeSymbol = "cursorarrow"
}

#if DEBUG
  #Preview("At a rail's foot, light and dark") {
    LightAndDark {
      RailWatching(
        state: PreviewStates.watchingBar,
        side: RailLayout.width(key: KeyRowLayout.key)
      ) { _ in }
      .frame(width: RailLayout.width(key: KeyRowLayout.key))
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
