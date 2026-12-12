/// What a connection's streams carried each way: the bytes Echo handed QUIC and took from it, frame headers and lane
/// bytes in, and the packets they took, each message a packet of its own after as many full ones as its bytes fill.
struct StreamCount: Equatable, Sendable {
  /// The way the connection's packets go, which decides how much each holds.
  var route = DataCount.Route.unknown
  var sentBytes = 0
  var sentPackets = 0
  var receivedBytes = 0
  var receivedPackets = 0

  /// One message of `bytes` handed to QUIC.
  mutating func sent(_ bytes: Int) {
    sentBytes += bytes
    sentPackets += 1 + bytes / DataCount.payload(over: route)
  }

  /// One message of `bytes` taken from QUIC.
  mutating func received(_ bytes: Int) {
    receivedBytes += bytes
    receivedPackets += 1 + bytes / DataCount.payload(over: route)
  }
}
