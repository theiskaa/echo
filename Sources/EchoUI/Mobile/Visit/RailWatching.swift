import SwiftUI

/// What a person who watches a Mac they may control has at a side of its picture in full screen: Actions, as first of
/// the keys' tools there (``RailTools``), and under it Take Control (``RailTake``).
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
      RailTake(state: state, side: side, send: send)
    }
    .dynamicTypeSize(...RailLayout.largestText)
  }
}

#if DEBUG
  #Preview("At a side, light and dark") {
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
