/// The viewer asks what it can open on the shared Mac by name: its windows and apps, and the commands of the app in
/// front there, as the person's list of actions opens. A Mac from before drops it and answers nothing.
public struct ThingsWanted: WireMessage {
  static let kind: UInt8 = 42

  /// Its number in the session, one higher each time, which every answer says.
  public let ask: UInt32

  /// Creates the ask.
  ///
  /// - Parameter ask: Its number in the session.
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
