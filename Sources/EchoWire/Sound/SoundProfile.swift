/// Everything about how sound goes, by one number: Opus at 48,000 samples a second, at a bit rate, in one or two
/// channels, in packets of 10 or 20 ms. The viewer asks for one; the shared Mac answers with it or one that costs less.
public enum SoundProfile: UInt8, Sendable, CaseIterable {
  /// A good local network: 96 kb/s stereo in 10 ms packets.
  case local = 1
  /// A healthy tailnet: 80 kb/s stereo in 20 ms packets.
  case tailnet = 2
  /// A relayed or poor path: 64 kb/s stereo in 20 ms packets.
  case poorPath = 3
  /// Cellular or a metered hotspot: 48 kb/s mono in 20 ms packets.
  case cellular = 4
  /// Low Data with Save Energy on: 32 kb/s mono in 20 ms packets.
  case lowData = 5

  /// Samples a second, in every profile.
  public static let sampleRate = 48_000

  /// The encoder's target, in bits a second for all channels together.
  public var bitRate: Int {
    switch self {
    case .local: 96_000
    case .tailnet: 80_000
    case .poorPath: 64_000
    case .cellular: 48_000
    case .lowData: 32_000
    }
  }

  /// One or two.
  public var channels: Int {
    switch self {
    case .local, .tailnet, .poorPath: 2
    case .cellular, .lowData: 1
    }
  }

  /// Samples of each channel in one packet: 480 is 10 ms, 960 is 20 ms.
  public var samplesPerPacket: Int {
    self == .local ? 480 : 960
  }

  /// How long one packet plays.
  public var packetDuration: Duration {
    .microseconds(samplesPerPacket * 1_000_000 / Self.sampleRate)
  }

  /// Whether it costs no more than `other` in bits and packets a second, as the shared Mac's choice may.
  public func costsNoMore(than other: SoundProfile) -> Bool {
    bitRate <= other.bitRate && samplesPerPacket >= other.samplesPerPacket
  }
}
