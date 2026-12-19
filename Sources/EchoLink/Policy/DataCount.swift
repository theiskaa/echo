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
    /// Whether the way was read: one whose path gave no address can't be told, and is counted as an IPv4 address
    /// outside the tailnet.
    var known = true

    /// A way that couldn't be read.
    static let unknown = Route(ipv6: false, tailnet: false, known: false)

    /// The route as the log names it, such as "IPv6 in the tailnet", or that it can't be told.
    var logLine: String {
      guard known else {
        return "a way it can't tell, counted as IPv4 on the LAN"
      }
      return "\(ipv6 ? "IPv6" : "IPv4") \(tailnet ? "in the tailnet" : "on the LAN")"
    }
  }

  // Sizes Echo can't read from Network. An estimate holds until checked against a capture of the same flow.
  // A packet's IPv4 and UDP headers, 20 and 8 bytes.
  private static let ipv4Headers = 28
  // A packet's IPv6 and UDP headers, 40 and 8 bytes.
  private static let ipv6Headers = 48
  // QUIC's short header: a byte of flags, an 8-byte connection ID and a 2-byte packet number. An estimate.
  private static let quicHeader = 11
  // The tag that seals each QUIC packet (RFC 9001).
  private static let tag = 16
  // A stream frame's type, stream, offset and length. An estimate.
  private static let streamFrame = 8
  // A datagram frame's type and length (RFC 9221).
  private static let datagramFrame = 3
  // An acknowledgement frame for one run of packets. An estimate.
  private static let ackFrame = 7
  // Tailscale's tunnel around each packet: WireGuard's header and tag, 32 bytes, and an outer IPv4 and UDP header. An
  // estimate.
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
  public static let zero = DataCount(sentBytes: 0, sentPackets: 0, receivedBytes: 0, receivedPackets: 0)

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

  /// Estimates what the streams' bytes and packets came to on their route, headers in, and the datagrams', each a
  /// packet of its own with a datagram frame's header. Each side acknowledges about every second packet it receives,
  /// as QUIC does by default (RFC 9000, and RFC 9221 for datagrams), in a small packet of its own.
  init(_ count: StreamCount) {
    let outer = count.route.tailnet ? Self.tunnel : 0
    let perPacket = Self.headers(over: count.route) + Self.streamFrame + outer
    let perDatagram = Self.headers(over: count.route) + Self.datagramFrame + outer
    let perAck = Self.headers(over: count.route) + Self.ackFrame + outer
    let sent = count.sentPackets + count.sentDatagrams
    let received = count.receivedPackets + count.receivedDatagrams
    sentPackets = sent + received / 2
    sentBytes =
      count.sentBytes + count.sentPackets * perPacket + count.sentDatagramBytes + count.sentDatagrams * perDatagram
      + received / 2 * perAck
    receivedPackets = received + sent / 2
    receivedBytes =
      count.receivedBytes + count.receivedPackets * perPacket + count.receivedDatagramBytes
      + count.receivedDatagrams * perDatagram + sent / 2 * perAck
  }

  /// The bytes of a message one packet holds on `route`.
  static func payload(over route: Route) -> Int {
    (route.tailnet ? tunnelMTU : mtu) - headers(over: route) - streamFrame
  }

  // A packet's IP, UDP and QUIC headers and its tag.
  private static func headers(over route: Route) -> Int {
    (route.ipv6 ? ipv6Headers : ipv4Headers) + quicHeader + tag
  }

  /// The count as the log shows it, its bytes as they are, to be set beside a capture's.
  var logLine: String {
    "sent about \(sentBytes) B in \(sentPackets) packets, "
      + "received about \(receivedBytes) B in \(receivedPackets) packets"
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
}
