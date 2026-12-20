/// What becomes of one datagram on its way, for a test of what loss, a second copy and lateness do.
public enum DatagramFate: Sendable, Equatable {
  /// It arrives, in its turn.
  case arrives
  /// It never arrives.
  case lost
  /// It arrives twice.
  case twice
  /// It arrives after the next `count` datagrams sent after it.
  case late(Int)
  /// The connection doesn't take it: its send fails.
  case refused
}
