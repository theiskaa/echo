/// The viewer asks once, after the shared Mac welcomed it again, for how the shared Mac repeats a held key, as a
/// viewer that makes the repeats at that pace does. A shared Mac answers only a viewer that asked.
public struct KeyRepeatWanted: WireMessage {
  static let kind: UInt8 = 30

  /// The ask.
  public init() {}

  init(from reader: inout ByteReader) throws(WireError) {}

  func write(to writer: inout ByteWriter) {}
}
