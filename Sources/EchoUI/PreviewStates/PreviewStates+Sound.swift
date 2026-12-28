#if DEBUG
  extension PreviewStates {
    /// The speaker in each of its looks.
    static var soundButtons: [SoundButtonState] {
      [
        SoundButtonState(look: .muted, label: "Hear Everly’s MacBook Pro", value: "Sound off"),
        SoundButtonState(look: .starting, label: "Mute Everly’s MacBook Pro", value: "Sound starting"),
        SoundButtonState(look: .playing, label: "Mute Everly’s MacBook Pro now", value: "Sound playing"),
        SoundButtonState(
          look: .refused,
          label: "Everly’s MacBook Pro isn’t sharing its sound now",
          value: "Sound not allowed"
        ),
        SoundButtonState(
          look: .unavailable,
          label: "Everly’s MacBook Pro’s sound isn’t available",
          value: "Sound not available"
        ),
      ]
    }
  }
#endif
