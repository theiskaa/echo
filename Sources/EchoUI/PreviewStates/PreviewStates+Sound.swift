#if DEBUG
  extension PreviewStates {
    /// The speaker in each of its looks.
    static var soundButtons: [SoundButtonState] {
      [
        SoundButtonState(look: .muted, label: "Hear Studio"),
        SoundButtonState(look: .starting, label: "Mute Studio"),
        SoundButtonState(look: .playing, label: "Mute Studio now"),
        SoundButtonState(look: .unavailable, label: "Studio's sound isn't available"),
      ]
    }
  }
#endif
