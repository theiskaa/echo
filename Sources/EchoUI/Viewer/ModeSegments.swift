import SwiftUI

/// Watch · Control as one capsule of two segments: among the picture's controls on the Mac's card, and on iOS's bar
/// more than one column wide, where it stands before the menu the other controls fold into, as the one control
/// switched in the middle of a visit. Control bounces once when the person clicks the picture while watching, and
/// neither is pressed while the Mac lets no one control it.
struct ModeSegments: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: Control bounces once.
  let pulse: Int
  /// Whether the two show their symbols alone, as where the bar or the card is narrow.
  var iconsOnly = false
  /// Whether it stands in iOS's bar, as tall as the bar's buttons and on their glass.
  var inBar = false
  let send: (MainEvent) -> Void

  var body: some View {
    SegmentedCapsule(
      label: state.modeLabel,
      items: state.modes,
      selected: state.chosen,
      iconsOnly: iconsOnly,
      pulse: pulse,
      glide: Motion.modeSegment,
      fades: Motion.modeSegmentFades,
      inBar: inBar
    ) { mode in
      send(.viewer(mode.event))
    }
    .disabled(!state.canControl)
  }
}

#if DEBUG
  #Preview("By their words and by their symbols, light and dark") {
    LightAndDark {
      VStack(spacing: Spacing.l) {
        ModeSegments(state: PreviewStates.controlling, pulse: 0) { _ in }
        ModeSegments(state: PreviewStates.controlling, pulse: 0, iconsOnly: true) { _ in }
      }
      .padding()
    }
  }
#endif
