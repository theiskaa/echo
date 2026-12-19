/// The shared Mac's answer to ``KeepsSentFilesWanted``: it keeps files sent to be kept (``FilePurpose/kept``). It is
/// sent as the ask is read, before the answer to any clock probe sent after the ask, so a viewer that hears that answer
/// first knows the Mac doesn't keep them, as one from before drops the ask and says nothing.
public struct KeepsSentFiles: WireMessage {
  static let kind: UInt8 = 35

  /// The answer.
  public init() {}

  init(from reader: inout ByteReader) throws(WireError) {}

  func write(to writer: inout ByteWriter) {}
}
