extension SoundOutput {
  /// This device's speaker.
  public static let live = SoundOutput { channels, pull, ended in
    guard let speaker = SoundSpeaker(channels: channels, pull: pull, ended: ended), await speaker.start() else {
      return nil
    }
    return SoundSink { await speaker.stop() }
  }
}
