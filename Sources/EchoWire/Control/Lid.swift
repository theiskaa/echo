/// Whether the shared Mac's lid is closed with nothing keeping it awake that way, a display and power both plugged in:
/// its screen is off and it sleeps within seconds of waking, locking as it does, so it can't be seen or unlocked from a
/// viewer until someone opens it. Sent as that starts, and at a session's start when it already has, then again as it
/// stops. A viewer from before drops it, as a kind it doesn't know.
public struct Lid: WireMessage {
  static let kind: UInt8 = 39

  /// Whether the lid is closed with nothing keeping the Mac awake.
  public let closed: Bool

  /// Says whether the shared Mac's lid is closed with nothing keeping it awake.
  ///
  /// - Parameter closed: Whether it is.
  public init(closed: Bool) {
    self.closed = closed
  }

  init(from reader: inout ByteReader) throws(WireError) {
    closed = try reader.flag()
  }

  func write(to writer: inout ByteWriter) {
    writer.flag(closed)
  }
}
