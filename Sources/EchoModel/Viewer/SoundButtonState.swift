/// The speaker, at the top right of the picture on a Mac and on a phone held sideways, and in the bar on iOS elsewhere:
/// whether the other Mac's sound plays here, what a press does and what VoiceOver says of it.
public struct SoundButtonState: Equatable, Sendable {
  /// How the speaker looks.
  public enum Look: Equatable, Sendable {
    /// Silent, as every visit starts.
    case muted
    /// Asked for, not yet playing.
    case starting
    /// Playing.
    case playing
    /// The other Mac won't send its sound now, as while it is locked.
    case refused
    /// The other Mac can't send its sound, or the way for it ended.
    case unavailable
  }

  /// How it looks.
  public var look: Look
  /// What it does when pressed, as VoiceOver and the pointer resting on it say: "Hear Studio", "Mute Studio".
  public var label: String
  /// How it stands, as VoiceOver says after the label: "Sound off", "Sound starting", "Sound playing".
  public var value: String
  /// Whether it takes a press: not while the person talks to type, when the other Mac's sound would be heard as words.
  public var isEnabled = true

  /// Creates the state.
  ///
  /// - Parameters:
  ///   - look: How it looks.
  ///   - label: What it does when pressed.
  ///   - value: How it stands.
  public init(look: Look, label: String, value: String) {
    self.look = look
    self.label = label
    self.value = value
  }

  /// What a press asks for: to hear the other Mac, or, once asked, to stop.
  public var pressHears: Bool {
    look != .playing && look != .starting
  }

  /// Whether it is drawn dimmed, as nothing plays and the other Mac said why.
  public var isDimmed: Bool {
    look == .refused || look == .unavailable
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
    case .refused:
      "speaker.slash"
    case .unavailable:
      "speaker.badge.exclamationmark"
    }
  }
}
