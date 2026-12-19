import EchoLink
import EchoWire

/// Which profile to ask for, from the way the link went as it connected and what the device says of its network now:
/// the richest over a cable on a local network, in 10 ms packets; on Wi-Fi, whose delivery stalls and bunches, the
/// same sound in 20 ms packets, half as many to lose or wait for; less over a tailnet, mono on cellular or a metered
/// network, the least in Low Data Mode while Echo saves for it, and the poor path's where the way can't be told.
public enum SoundRoute {
  // Each packet's own bytes beyond its sound: Echo's 21-byte header, then about 60 of QUIC (a short header, the
  // datagram frame and a 16-byte tag), UDP (8) and IPv4 (20). Counted from the formats, not measured on a link.
  private static let packetBytes = 80

  /// The profile to ask for.
  ///
  /// - Parameters:
  ///   - interface: The kind of interface the link went over as it connected, nil where unknown.
  ///   - overTailnet: Whether the other Mac's address is a tailnet one, nil where unknown.
  ///   - network: What the device says of its network now.
  /// - Returns: The profile.
  static func profile(
    interface: LinkInterface?,
    overTailnet: Bool?,
    network: SoundNetwork = SoundNetwork()
  ) -> SoundProfile {
    if network.lowData {
      return .lowData
    }
    if network.metered {
      return .cellular
    }
    return switch (interface, overTailnet) {
    case (.cellular, _): .cellular
    case (_, true): .tailnet
    case (.wired, false): .local
    case (.wifi, false): .tailnet
    default: .poorPath
    }
  }

  /// About how many bytes an hour of sound costs in a profile while something plays: its bit rate, and each packet's
  /// own bytes. Silence costs next to nothing, as it sends one packet and then none.
  ///
  /// - Parameter profile: The profile.
  /// - Returns: The bytes.
  public static func bytesPerHour(_ profile: SoundProfile) -> Int {
    let packetsPerSecond = SoundProfile.sampleRate / profile.samplesPerPacket
    let perSecond = profile.bitRate / 8 + packetsPerSecond * packetBytes
    return perSecond * 3_600
  }
}
