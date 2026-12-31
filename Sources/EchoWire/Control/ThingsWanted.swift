/// The viewer asks what it can open on the shared Mac by name: its windows and apps, and, where it wants them, the
/// commands of the app in front there. A Mac from before drops it and answers nothing.
public struct ThingsWanted: WireMessage {
  static let kind: UInt8 = 42

  /// Its number in the session, one higher each time, which every answer says.
  public let ask: UInt32
  /// Whether the commands are wanted too, which take the longest to read.
  public let commands: Bool

  /// Creates the ask.
  ///
  /// - Parameters:
  ///   - ask: Its number in the session.
  ///   - commands: Whether the commands are wanted too.
  public init(ask: UInt32, commands: Bool) {
    self.ask = ask
    self.commands = commands
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    commands = try reader.flag()
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.flag(commands)
  }
}
