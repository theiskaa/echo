/// What a connection's streams carried each way: the bytes Echo handed QUIC and took from it, frame headers and lane
/// bytes in, and in how many messages, each a lane's message, a stream's lane byte or its end.
struct StreamCount: Equatable, Sendable {
  var sentBytes = 0
  var sentMessages = 0
  var receivedBytes = 0
  var receivedMessages = 0

  /// One message of `bytes` handed to QUIC.
  mutating func sent(_ bytes: Int) {
    sentBytes += bytes
    sentMessages += 1
  }

  /// One message of `bytes` taken from QUIC.
  mutating func received(_ bytes: Int) {
    receivedBytes += bytes
    receivedMessages += 1
  }
}
