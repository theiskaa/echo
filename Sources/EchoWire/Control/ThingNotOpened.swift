/// What the viewer asked to open of an ask's answer (``OpenThing``) wasn't opened: the window closed, the app is gone,
/// the command is off now or its app no longer in front, or it came too late.
public struct ThingNotOpened: WireMessage {
  static let kind: UInt8 = 45

  /// The ask whose answer named it.
  public let ask: UInt32

  /// Creates the word.
  ///
  /// - Parameter ask: The ask whose answer named it.
  public init(ask: UInt32) {
    self.ask = ask
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
  }
}
