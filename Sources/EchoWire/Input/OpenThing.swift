/// The viewer opens a window, an app or a menu command the shared Mac named in answer to its ask (``ThingsWanted``),
/// in turn with its typing and clicks. Sent only to a Mac that answered one, as one from before would end the session.
public struct OpenThing: WireMessage {
  static let kind: UInt8 = 12

  /// The ask whose answer named it.
  public let ask: UInt32
  /// What it is.
  public let what: ThingKind
  /// Its number: a window's id, or an app's or a command's place in its list.
  public let number: UInt32
  /// When the viewer sent it, in nanoseconds of its host time: zero until ``InputMessage/stamped(_:)`` stamps it as
  /// it is queued, so the shared Mac can tell input held up by a stall from input sent now.
  public var sent: UInt64 = 0

  /// Creates the message.
  ///
  /// - Parameters:
  ///   - ask: The ask whose answer named it.
  ///   - what: What it is.
  ///   - number: Its number there.
  public init(ask: UInt32, what: ThingKind, number: UInt32) {
    self.ask = ask
    self.what = what
    self.number = number
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    what = try reader.choice()
    number = try reader.u32()
    sent = try reader.u64()
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.u8(what.rawValue)
    writer.u32(number)
    writer.u64(sent)
  }
}
