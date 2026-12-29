import SwiftUI

/// The speaker at the top right of the picture, on a Mac and on a phone held sideways, which has no bar for its mark
/// (``SoundMark``): a symbol on a dark round chip, as Show Map is over the picture, that plays the other Mac's sound
/// here or mutes it. It pulses while sound is asked for and not yet playing. It takes its own press, so a press on it
/// never reaches the other Mac.
public struct SoundButton: View {
  // The room its reach goes past what it draws, each way.
  private static let reachRoom = (ViewerLayout.soundReach - ViewerLayout.soundButton) / 2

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
        .dynamicTypeSize(...ViewerLayout.soundLargestText)
        .foregroundStyle(Colors.overlayText)
        .opacity(state.isDimmed ? ViewerLayout.soundDimmed : 1)
        .contentTransition(.symbolEffect(.replace))
        .symbolEffect(.pulse, isActive: state.look == .starting)
        .frame(width: ViewerLayout.soundButton, height: ViewerLayout.soundButton)
        .background(Colors.overlay, in: Circle())
        // Reached a touch's width each way, though it draws smaller, and laid out at the size it draws.
        .padding(Self.reachRoom)
        .contentShape(Rectangle())
        .padding(-Self.reachRoom)
        .modifier(PointerLight(outline: .circle))
    }
    .buttonStyle(.plain)
    .disabled(!state.isEnabled)
    .named(state.label)
    .accessibilityValue(state.value)
    .accessibilityShowsLargeContentViewer()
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
