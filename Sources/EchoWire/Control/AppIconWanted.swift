/// The viewer asks for the icon of an app the shared Mac named, one at a time, for a row the person sees.
public struct AppIconWanted: WireMessage {
  static let kind: UInt8 = 46

  /// The ask whose answer named the app.
  public let ask: UInt32
  /// The app's place in that answer, from 0.
  public let app: UInt16

  /// Creates the ask.
  ///
  /// - Parameters:
  ///   - ask: The ask whose answer named the app.
  ///   - app: The app's place in that answer, from 0.
  public init(ask: UInt32, app: UInt16) {
    self.ask = ask
    self.app = app
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    app = try reader.u16()
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.u16(app)
  }
}
