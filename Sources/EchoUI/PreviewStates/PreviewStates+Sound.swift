#if DEBUG
  extension PreviewStates {
    /// The speaker in each of its looks.
    static var soundButtons: [SoundButtonState] {
      [
        SoundButtonState(look: .muted, label: "Hear Studio", value: "Sound off"),
        SoundButtonState(look: .starting, label: "Mute Studio", value: "Sound starting"),
        SoundButtonState(look: .playing, label: "Mute Studio now", value: "Sound playing"),
        SoundButtonState(look: .refused, label: "Studio isn't sharing its sound now", value: "Sound not allowed"),
        SoundButtonState(look: .unavailable, label: "Studio's sound isn't available", value: "Sound not available"),
      ]
    }
  }
#endif
