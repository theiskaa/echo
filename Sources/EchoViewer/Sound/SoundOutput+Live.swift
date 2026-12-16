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
        losses: { session.losses }
      )
    }
  #else
    /// This Mac's speaker. A Mac has no audio session to share; each time its default output goes away is counted
    /// from when this is first used.
    public static let live: SoundOutput = {
      let losses = OutputLosses.live
      return SoundOutput(
        open: { channels, pull, ended in
          guard let speaker = SoundSpeaker(channels: channels, pull: pull, session: nil, ended: ended),
            await speaker.start()
          else {
            return nil
          }
          return SoundSink { await speaker.stop() }
        },
        losses: { losses.count }
      )
    }()
  #endif
}
