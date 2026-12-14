#if DEBUG
  extension PreviewStates {
    /// The speaker in each of its looks.
    static var soundButtons: [SoundButtonState] {
      [
        SoundButtonState(look: .muted, label: "Hear Studio", value: "Off"),
        SoundButtonState(look: .starting, label: "Mute Studio", value: "Starting"),
        SoundButtonState(look: .playing, label: "Mute Studio now", value: "Playing"),
        SoundButtonState(look: .refused, label: "Studio isn't sharing its sound now", value: "Not shared now"),
        SoundButtonState(look: .unavailable, label: "Studio's sound isn't available", value: "Not available"),
      ]
    }
  }
#endif
