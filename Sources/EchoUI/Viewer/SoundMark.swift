import SwiftUI

/// The other Mac's sound beside its name and where it stands, in the bar over a visit on iOS: a quiet symbol that says
/// whether it plays here and, tapped, plays it or mutes it, so nothing stands over the picture; held sideways a phone
/// has no bar, and the speaker stands on the picture instead (``SoundButton``). It pulses while sound is asked for and
/// not yet playing.
struct SoundMark: View {
  let state: SoundButtonState
  /// How far a tap reaches past the symbol.
  var reach = ViewerLayout.markReach(beside: nil)
  /// Asks to hear the sound (true), or mutes it (false), as the mark drawn offers.
  let press: (Bool) -> Void

  var body: some View {
    Button {
      press(state.pressHears)
    } label: {
      Image(systemName: state.symbol)
        .font(Typography.soundMark)
        .foregroundStyle(Colors.secondaryLabel)
        .opacity(state.isDimmed ? ViewerLayout.soundDimmed : 1)
        .contentTransition(.symbolEffect(.replace))
        .symbolEffect(.pulse, isActive: state.look == .starting)
        // Reached a touch's width round it, though laid out at the size it draws.
        .padding(reach)
        .contentShape(Rectangle())
        .padding(reach.negated)
    }
    .buttonStyle(.plain)
    .disabled(!state.isEnabled)
    .fixedSize()
    .help(state.label)
    .animation(Motion.strong(Motion.crossFade), value: state.look)
  }
}

#if DEBUG
  #Preview("Muted, starting, playing, refused and unavailable, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach(PreviewStates.soundButtons, id: \.label) { state in
          SoundMark(state: state) { _ in }
        }
      }
      .padding(Spacing.l)
      .background(Colors.page)
    }
  }
#endif
