import SwiftUI

/// The speaker at the top right of the picture on a Mac: a symbol on a dark round chip, as Show Map is over the
/// picture, that plays the other Mac's sound here or mutes it. It pulses while sound is asked for and not yet playing.
/// It takes its own press, so a press on it never reaches the other Mac.
public struct SoundButton: View {
  let state: SoundButtonState
  let press: (Bool) -> Void

  /// Creates the speaker.
  ///
  /// - Parameters:
  ///   - state: How it looks.
  ///   - press: Asks to hear the sound (true), or mutes it (false), as the speaker drawn offers.
  public init(state: SoundButtonState, press: @escaping (Bool) -> Void) {
    self.state = state
    self.press = press
  }

  /// The speaker on its chip.
  public var body: some View {
    Button {
      press(state.pressHears)
    } label: {
      Image(systemName: state.symbol)
        .font(Typography.callout)
        .foregroundStyle(Colors.overlayText)
        .opacity(state.isDimmed ? ViewerLayout.soundDimmed : 1)
        .contentTransition(.symbolEffect(.replace))
        .symbolEffect(.pulse, isActive: state.look == .starting)
        .frame(width: ViewerLayout.soundButton, height: ViewerLayout.soundButton)
        .background(Colors.overlay, in: Circle())
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .help(state.label)
    .accessibilityLabel(state.label)
    .accessibilityValue(state.value)
    .animation(Motion.strong(Motion.crossFade), value: state.look)
  }
}

#if DEBUG
  #Preview("Muted, starting, playing, refused and unavailable, over a picture") {
    HStack(spacing: Spacing.l) {
      ForEach(PreviewStates.soundButtons, id: \.label) { state in
        SoundButton(state: state) { _ in }
      }
    }
    .padding(Spacing.l)
    .background(.teal)
  }
#endif
