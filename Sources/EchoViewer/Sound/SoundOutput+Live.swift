extension SoundOutput {
  #if os(iOS)
    /// This device's speaker, each one sharing the app's audio session.
    ///
    /// - Parameter session: The audio session the app's speakers share, made once for the app's life.
    /// - Returns: The speaker.
    public static func live(sharing session: SpeakerSession) -> SoundOutput {
      SoundOutput(
        open: { channels, pull, ended in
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
    /// This Mac's speaker. A Mac has no audio session to share: a press marks the default output it was made on, and
    /// that device no longer there is its going away.
    public static let live =
      SoundOutput(
        open: { channels, pull, ended in
          guard let speaker = SoundSpeaker(channels: channels, pull: pull, session: nil, ended: ended),
            await speaker.start()
          else {
            return nil
          }
          return SoundSink { await speaker.stop() }
        },
        mark: { OutputMark(device: MacOutputs.current()) },
        lost: { mark in mark.gone(losses: 0, isThere: MacOutputs.isThere) }
      )
  #endif
}
