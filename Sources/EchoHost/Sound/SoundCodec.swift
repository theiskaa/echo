/// What turns a packet's samples into Opus: Apple's encoder, or a stand-in in tests.
protocol SoundCodec: AnyObject {
  /// The channels, interleaved.
  var channels: Int { get }
  /// The samples a packet holds, in each channel.
  var frames: Int { get }

  /// Encodes one packet's samples; nil when it made none of them.
  func encode(_ samples: [Float]) -> [UInt8]?

  /// Starts afresh, so nothing of the sound before carries into what comes next.
  func reset()
}
