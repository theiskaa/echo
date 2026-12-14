/// The speaker at the top right of the picture: whether the other Mac's sound plays here, and what it is called.
public struct SoundButtonState: Equatable, Sendable {
  /// How the speaker looks.
  public enum Look: Equatable, Sendable {
    /// Silent, as every visit starts.
    case muted
    /// Asked for, not yet playing.
    case starting
    /// Playing.
    case playing
    /// The other Mac can't, or won't, send its sound now.
    case unavailable
  }

  /// How it looks.
  public var look: Look
  /// What it does when pressed, as VoiceOver and the pointer resting on it say: "Hear Studio", "Mute Studio".
  public var label: String

  /// Creates the state.
  ///
  /// - Parameters:
  ///   - look: How it looks.
  ///   - label: What it does when pressed.
  public init(look: Look, label: String) {
    self.look = look
    self.label = label
  }

  /// Whether sound was asked for, so a press stops it.
  public var isOn: Bool {
    look == .playing || look == .starting
  }

  /// The speaker's symbol.
  public var symbol: String {
    switch look {
    case .muted:
      "speaker.slash.fill"
    case .starting:
      "speaker.fill"
    case .playing:
      "speaker.wave.2.fill"
    case .unavailable:
      "speaker.slash"
    }
  }
}
