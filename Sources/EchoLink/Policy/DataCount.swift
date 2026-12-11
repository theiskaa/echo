import Foundation

/// What a link carried each way as IP packets and their bytes, the measure a data plan counts in: estimated from the
/// bytes Echo handed QUIC and took from it, with each packet's headers added back, as Network's own report counts
/// nothing on a QUIC connection (macOS 27.2). Left out: the handshake, QUIC's keep-alive pings, and what it sends again
/// after a loss.
public struct DataCount: Equatable, Sendable {
  /// The way a link's packets go, which decides their headers and how much each holds.
  public struct Route: Equatable, Sendable {
    /// Whether the other Mac's address is IPv6.
    let ipv6: Bool
    /// Whether the packets go inside Tailscale's tunnel.
    let tailnet: Bool

    /// An IPv4 address outside the tailnet.
    static let lan = Route(ipv6: false, tailnet: false)
  }

  // Each an estimate until checked against a capture of the same flow:
  // A packet's IPv4 and UDP headers, 20 and 8 bytes.
  private static let ipv4Headers = 28
  // A packet's IPv6 and UDP headers, 40 and 8 bytes.
  private static let ipv6Headers = 48
  // QUIC's short header: a byte of flags, an 8-byte connection ID and a 2-byte packet number.
  private static let quicHeader = 11
  // The tag that seals each QUIC packet (RFC 9001).
  private static let tag = 16
  // A stream frame's type, stream, offset and length.
  private static let streamFrame = 8
  // An acknowledgement frame for one run of packets.
  private static let ackFrame = 7
  // Tailscale's tunnel around each packet: WireGuard's header and tag, 32 bytes, and an outer IPv4 and UDP header.
  private static let tunnel = 60
  // The largest packet on Ethernet and Wi-Fi.
  private static let mtu = 1_500
  // The largest packet inside Tailscale's tunnel, its interface's MTU.
  private static let tunnelMTU = 1_280

  /// The bytes sent, headers in.
  public var sentBytes: Int
  /// The packets sent.
  public var sentPackets: Int
  /// The bytes received, headers in.
  public var receivedBytes: Int
  /// The packets received.
  public var receivedPackets: Int

  /// Nothing carried.
  public static let none = DataCount(sentBytes: 0, sentPackets: 0, receivedBytes: 0, receivedPackets: 0)

  /// A count.
  ///
  /// - Parameters:
  ///   - sentBytes: The bytes sent, headers in.
  ///   - sentPackets: The packets sent.
  ///   - receivedBytes: The bytes received, headers in.
  ///   - receivedPackets: The packets received.
  package init(sentBytes: Int, sentPackets: Int, receivedBytes: Int, receivedPackets: Int) {
    self.sentBytes = sentBytes
    self.sentPackets = sentPackets
    self.receivedBytes = receivedBytes
    self.receivedPackets = receivedPackets
  }

  /// Estimates what the streams' bytes came to as packets on `route`. Each message ends in a packet of its own, after
  /// as many full ones as its bytes fill. Each side acknowledges about every second packet it receives, as QUIC does
  /// by default (RFC 9000), in a small packet of its own.
  init(_ count: StreamCount, over route: Route) {
    let inner = route.ipv6 ? Self.ipv6Headers : Self.ipv4Headers
    let outer = route.tailnet ? Self.tunnel : 0
    let payload = (route.tailnet ? Self.tunnelMTU : Self.mtu) - inner - Self.quicHeader - Self.tag - Self.streamFrame
    let perPacket = inner + Self.quicHeader + Self.tag + Self.streamFrame + outer
    let perAck = inner + Self.quicHeader + Self.ackFrame + Self.tag + outer
    let sent = count.sentMessages + count.sentBytes / payload
    let received = count.receivedMessages + count.receivedBytes / payload
    sentPackets = sent + received / 2
    sentBytes = count.sentBytes + sent * perPacket + received / 2 * perAck
    receivedPackets = received + sent / 2
    receivedBytes = count.receivedBytes + received * perPacket + sent / 2 * perAck
  }

  /// Both ways together, in bytes.
  public var bytes: Int {
    sentBytes + receivedBytes
  }

  /// The count as the log shows it.
  public var logLine: String {
    "sent about \(Self.size(sentBytes)) in \(sentPackets) packets, received about \(Self.size(receivedBytes)) in "
      + "\(receivedPackets)"
  }

  /// Two counts added up, as a visit adds its sessions'.
  public static func + (lhs: DataCount, rhs: DataCount) -> DataCount {
    DataCount(
      sentBytes: lhs.sentBytes + rhs.sentBytes,
      sentPackets: lhs.sentPackets + rhs.sentPackets,
      receivedBytes: lhs.receivedBytes + rhs.receivedBytes,
      receivedPackets: lhs.receivedPackets + rhs.receivedPackets
    )
  }

  private static func size(_ bytes: Int) -> String {
    ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .decimal)
  }
}
