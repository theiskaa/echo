extension SoundOutput {
  /// This device's speaker.
  public static let live = SoundOutput { channels, ended in
    guard let speaker = SoundSpeaker(channels: channels, ended: ended), await speaker.start() else {
      return nil
    }
    return SoundSink(play: { await speaker.play($0) }, stop: { await speaker.stop() })
  }
}
