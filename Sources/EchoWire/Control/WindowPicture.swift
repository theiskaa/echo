import Foundation

/// The top of a window the shared Mac named, as a picture, for a viewer that asked.
public struct WindowPicture: WireMessage {
  static let kind: UInt8 = 49
  /// The most bytes a picture takes, as clock replies wait behind it on the lane: at 200 KB a second it goes in 0.16 s,
  /// under the 0.25 s a viewer waits for one. At 520 by 280 pixels 14 windows' took 19 KB, median, and 24 KB at most.
  public static let longest = 32 * 1_024

  /// The ask whose answer named the window.
  public let ask: UInt32
  /// The window, as ``MacWindow/id``.
  public let window: UInt32
  /// The picture as a JPEG, no larger than was asked; empty where there is none to send.
  public let jpeg: Data

  /// Creates the answer, with no picture where it takes more than ``longest``.
  ///
  /// - Parameters:
  ///   - wanted: What it answers.
  ///   - jpeg: The picture as a JPEG; nil for none.
  public init(answering wanted: WindowPictureWanted, jpeg: Data?) {
    ask = wanted.ask
    window = wanted.window
    self.jpeg = jpeg.flatMap { $0.count <= Self.longest ? $0 : nil } ?? Data()
  }

  var capacity: Int {
    Framing.headerSize + 4 + 4 + 2 + jpeg.count
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    window = try reader.u32()
    let count = Int(try reader.u16())
    guard count <= Self.longest else {
      throw .unknownValue
    }
    jpeg = try reader.bytes(count)
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.u32(window)
    writer.u16(UInt16(jpeg.count))
    writer.bytes(jpeg)
  }
}
