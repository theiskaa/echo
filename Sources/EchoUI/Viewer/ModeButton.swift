import SwiftUI

/// Watch and Control as one round button, where a narrow bar has room for one beside the menu its controls fold into:
/// it shows the mode the visit is in, the pointer lit in the status colour while controlling and the eye while
/// watching, and a tap switches to the other. As the mode changes the symbol gives way to the other in its place, each
/// in its own ink (``Motion/symbolSwap(still:)``), so the ink never turns on its own first; with Reduce Motion the two
/// only fade, across each other. The switch's tap is felt from the picture (``PictureCard``), whatever switched. It is
/// as large as the menu beside it in their group. VoiceOver names the mode and hints how to switch, with the shortcut
/// that switches too; greyed out, it says why.
struct ModeButton: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: the button bounces once.
  let pulse: Int
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.statusColor) private var status

  var body: some View {
    Button {
      send(.viewer(state.chosen.other.event))
    } label: {
      ZStack {
        Image(systemName: shown.symbol ?? "")
          .foregroundStyle(shown.accent ? status.fill : Color.primary)
          .id(state.chosen)
          .transition(Motion.symbolSwap(still: reduceMotion))
      }
      .symbolEffect(.bounce, value: pulse)
      .barGlyph()
      .modifier(PointerLight(outline: .circle))
    }
    .buttonStyle(.plain)
    .modifier(ModeSwitchMotion(value: state.chosen))
    .help(state.modeHint)
    .accessibilityLabel(shown.title)
    .accessibilityHint(state.modeHint)
    .accessibilityShowsLargeContentViewer()
    .disabled(!state.canControl)
  }

  // The mode the visit is in, as the two segments show it elsewhere.
  private var shown: SegmentedCapsule<ViewerMode>.Item {
    state.item(state.chosen)
  }
}

#if DEBUG
  #Preview("Controlling and watching") {
    HStack(spacing: Spacing.l) {
      ModeButton(state: PreviewStates.controlling, pulse: 0) { _ in }
      ModeButton(state: PreviewStates.mobileWatched, pulse: 0) { _ in }
    }
    .padding()
  }
#endif
