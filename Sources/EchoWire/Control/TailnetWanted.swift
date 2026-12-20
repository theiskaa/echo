/// The viewer asks once, after it is let in, for the shared Mac's tailnet's Macs, as a device that can't read
/// Tailscale itself does. A Mac viewer never asks.
public struct TailnetWanted: WireMessage {
  static let kind: UInt8 = 27

  /// The ask.
  public init() {}

  init(from reader: inout ByteReader) throws(WireError) {}

  func write(to writer: inout ByteWriter) {}
}
