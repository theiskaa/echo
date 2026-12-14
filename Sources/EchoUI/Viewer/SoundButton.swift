import SwiftUI

/// The speaker at the top right of the picture: a symbol on a dark round chip, as the notes over the picture are, that
/// plays the other Mac's sound here or mutes it. It takes its own press, so a press on it never reaches the other Mac.
public struct SoundButton: View {
  let state: SoundButtonState
  let toggle: () -> Void

  /// Creates the speaker.
  ///
  /// - Parameters:
  ///   - state: How it looks.
  ///   - toggle: Plays the sound, or mutes it.
  public init(state: SoundButtonState, toggle: @escaping () -> Void) {
    self.state = state
    self.toggle = toggle
  }

  /// The speaker on its chip.
  public var body: some View {
    Button(action: toggle) {
      Image(systemName: state.symbol)
        .font(Typography.callout)
        .foregroundStyle(Palette.overlayText)
        .opacity(state.look == .unavailable ? ViewerLayout.soundDimmed : 1)
        .contentTransition(.symbolEffect(.replace))
        .frame(width: ViewerLayout.soundButton, height: ViewerLayout.soundButton)
        .background(Palette.overlay, in: Circle())
        .contentShape(Circle())
    }
    .buttonStyle(.plain)
    .help(state.label)
    .accessibilityLabel(state.label)
    .animation(Motion.strong(Motion.crossFade), value: state.look)
  }
}

#if DEBUG
  #Preview("Muted, starting, playing and unavailable, over a picture") {
    HStack(spacing: Spacing.l) {
      ForEach(PreviewStates.soundButtons, id: \.label) { state in
        SoundButton(state: state) {}
      }
    }
    .padding(Spacing.l)
    .background(.teal)
  }
#endif
