/// The viewer asks once, after the session's second welcome, whether the shared Mac keeps files sent to be kept, as an
/// iPad or iPhone does before it offers any. A Mac viewer never asks yet.
public struct KeepsSentFilesWanted: WireMessage {
  static let kind: UInt8 = 36

  /// The ask.
  public init() {}

  init(from reader: inout ByteReader) throws(WireError) {}

  func write(to writer: inout ByteWriter) {}
}
