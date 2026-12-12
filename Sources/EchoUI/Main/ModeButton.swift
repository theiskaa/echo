import SwiftUI

/// Watch and Control as one round button, where a narrow bar has room for one beside the menu its controls fold into:
/// it shows the mode the visit is in, the pointer lit in the accent while controlling and the eye while watching, and
/// a tap switches to the other. As the mode changes the symbol morphs into the other and its ink cross-fades, with a
/// light tap; with Reduce Motion the two only cross-fade. It is as large as the menu and Disconnect beside it in their
/// group. VoiceOver names the mode and hints how to switch, with the shortcut that switches too; greyed out, it says
/// why.
struct ModeButton: View {
  let state: ViewerChromeState
  /// Bumped when the person clicks the picture while watching: the button bounces once.
  let pulse: Int
  let send: (MainEvent) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    Button {
      send(.viewer(state.chosen.other.event))
    } label: {
      Image(systemName: shown.symbol ?? "")
        .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
        .symbolEffect(.bounce, value: pulse)
        .foregroundStyle(shown.accent ? Color.accentColor : Color.primary)
        .barGlyph()
    }
    .buttonStyle(.plain)
    .animation(reduceMotion ? Motion.reduced : Motion.modeChange, value: state.chosen)
    .sensoryFeedback(.impact(weight: .light), trigger: state.chosen)
    .help(state.modeHint)
    .accessibilityLabel(shown.title)
    .accessibilityHint(state.modeHint)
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
