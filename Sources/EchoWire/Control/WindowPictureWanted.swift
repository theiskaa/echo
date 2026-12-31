/// The viewer asks for a picture of a window the shared Mac named, one at a time, for a tile the person sees.
public struct WindowPictureWanted: WireMessage {
  static let kind: UInt8 = 48
  /// The most pixels a picture is wide or tall.
  public static let mostSide: UInt16 = 2_048

  /// The ask whose answer named the window.
  public let ask: UInt32
  /// The window, as ``MacWindow/id``.
  public let window: UInt32
  /// The most pixels it shows across.
  public let width: UInt16
  /// The most pixels it shows down: the window's top is cut to this shape.
  public let height: UInt16

  /// Creates the ask, its size held between 1 and ``mostSide`` either way.
  ///
  /// - Parameters:
  ///   - ask: The ask whose answer named the window.
  ///   - window: The window's id.
  ///   - width: The most pixels it shows across.
  ///   - height: The most pixels it shows down.
  public init(ask: UInt32, window: UInt32, width: UInt16, height: UInt16) {
    self.ask = ask
    self.window = window
    self.width = min(max(width, 1), Self.mostSide)
    self.height = min(max(height, 1), Self.mostSide)
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    window = try reader.u32()
    width = try reader.u16()
    height = try reader.u16()
    let sides = 1...Self.mostSide
    guard sides.contains(width), sides.contains(height) else {
      throw .unknownValue
    }
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.u32(window)
    writer.u16(width)
    writer.u16(height)
  }
}
