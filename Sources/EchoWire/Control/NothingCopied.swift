/// The shared Mac's answer to a let go that sent nothing copied there: nothing new was copied, or what was can't go.
/// A viewer that asked for what was copied there says so at once, rather than wait for an answer that never comes. It
/// counts the let goes the Mac had heard in the session as it read, so a viewer takes it only as the answer to the
/// newest let go it sent. A viewer from before drops it, as a kind it doesn't know.
public struct NothingCopied: WireMessage {
  static let kind: UInt8 = 37

  /// How many let goes the shared Mac had heard in the session as it read its clipboard.
  public let heard: UInt32

  /// The answer.
  ///
  /// - Parameter heard: How many let goes the shared Mac had heard in the session as it read.
  public init(heard: UInt32) {
    self.heard = heard
  }

  init(from reader: inout ByteReader) throws(WireError) {
    heard = try reader.u32()
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(heard)
  }
}
