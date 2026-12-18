/// The shared Mac's answer to a let go that sent nothing copied there: nothing new was copied, or what was can't go.
/// A viewer that asked for what was copied there says so at once, rather than wait for an answer that never comes. A
/// viewer from before drops it, as a kind it doesn't know.
public struct NothingCopied: WireMessage {
  static let kind: UInt8 = 37

  /// The answer.
  public init() {}

  init(from reader: inout ByteReader) throws(WireError) {}

  func write(to writer: inout ByteWriter) {}
}
