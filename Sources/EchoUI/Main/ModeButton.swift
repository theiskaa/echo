import SwiftUI

/// Watch and Control as one round button, where a narrow bar has room for one beside the menu its controls fold into:
/// it shows the mode the visit is in, the pointer lit in the accent while controlling and the eye while watching, and a
/// tap switches to the other. It is a bar button as the menu and Disconnect beside it are, so it takes their size,
/// glass and baseline. VoiceOver names the mode and hints how to switch, with the shortcut that switches too; greyed
/// out, it says why.
struct ModeButton: View {
  let state: ViewerChromeState
  /// Watch and Control, as the two segments show them elsewhere.
  let modes: [SegmentedCapsule<ViewerMode>.Item]
  /// Bumped when the person clicks the picture while watching: the button bounces once.
  let pulse: Int
  let send: (MainEvent) -> Void

  var body: some View {
    if let shown = modes.first(where: { $0.value == state.chosen }) {
      Button {
        send(.viewer(state.chosen == .watching ? .control : .watch))
      } label: {
        Label(shown.title, systemImage: shown.symbol ?? "")
          .symbolEffect(.bounce, value: pulse)
      }
      .labelStyle(.iconOnly)
      .tint(shown.accent ? Color.accentColor : nil)
      .help(state.modeHint)
      .accessibilityLabel(shown.title)
      .accessibilityHint(state.modeHint)
      .disabled(!state.canControl)
    }
  }
}
