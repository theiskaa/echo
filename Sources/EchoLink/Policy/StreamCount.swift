/// What a connection carried each way: the bytes Echo handed QUIC and took from it, frame headers and lane bytes in,
/// and the packets they took, each stream message a packet of its own after as many full ones as its bytes fill, and
/// each datagram a packet of its own, as QUIC never splits one.
struct StreamCount: Equatable, Sendable {
  /// The way the connection's packets go, which decides how much each holds.
  var route = DataCount.Route.unknown
  var sentBytes = 0
  var sentPackets = 0
  var receivedBytes = 0
  var receivedPackets = 0
  var sentDatagrams = 0
  var sentDatagramBytes = 0
  var receivedDatagrams = 0
  var receivedDatagramBytes = 0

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

  /// One datagram of `bytes` handed to QUIC.
  mutating func sentDatagram(_ bytes: Int) {
    sentDatagrams += 1
    sentDatagramBytes += bytes
  }

  /// One datagram of `bytes` taken from QUIC.
  mutating func receivedDatagram(_ bytes: Int) {
    receivedDatagrams += 1
    receivedDatagramBytes += bytes
  }
}
