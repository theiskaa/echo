/// Whether the viewer wants to hear where the shared Mac's focus is with no region shown, as an iPad does while the
/// person controls it with no hardware keyboard attached, so its on-screen keyboard follows the Mac's text fields, or
/// zoomed past Fit, so its view follows the caret. The newest stands; every session starts with none wanted.
public struct FocusWanted: WireMessage {
  static let kind: UInt8 = 24

  /// True to hear the focus with no region shown; false to stop.
  public let wanted: Bool

  /// Asks to hear the focus, or stops asking.
  public init(_ wanted: Bool) {
    self.wanted = wanted
  }

  init(from reader: inout ByteReader) throws(WireError) {
    wanted = try reader.flag()
  }

  func write(to writer: inout ByteWriter) {
    writer.flag(wanted)
  }
}
