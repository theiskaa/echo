extension SoundOutput {
  #if os(iOS)
    /// This device's speaker, each one sharing the app's audio session.
    ///
    /// - Parameter session: The audio session the app's speakers share, made once for the app's life.
    /// - Returns: The speaker.
    public static func live(sharing session: SpeakerSession) -> SoundOutput {
      SoundOutput(
        open: { channels, pull, ended, _ in
          let made = SoundSpeaker(channels: channels, pull: pull, session: session, ended: ended)
          guard let speaker = made, await speaker.start() else {
            return nil
          }
          return SoundSink { await speaker.stop() }
        },
        mark: { OutputMark(losses: session.losses) },
        lost: { mark in mark.gone(losses: session.losses) { _ in true } }
      )
    }
  #else
    /// This Mac's speaker. A Mac has no audio session to share: a press marks the default output it was made on, moved
    /// on as the speaker follows a new one, and that output, or a device it plays through, no longer there is its
    /// going away, as is the default output moving off the headphones or AirPods it was; one that couldn't be read
    /// never plays.
    public static let live =
      SoundOutput(
        open: { channels, pull, ended, moved in
          let made = SoundSpeaker(channels: channels, pull: pull, session: nil, ended: ended, moved: moved)
          guard let speaker = made, await speaker.start()
          else {
            return nil
          }
          return SoundSink { await speaker.stop() }
        },
        mark: { MacOutputs.current() },
        lost: { mark in
          mark.gone(losses: 0, isThere: MacOutputs.isThere) || mark.leftPersonal(for: MacOutputs.current())
        }
      )
  #endif
}
