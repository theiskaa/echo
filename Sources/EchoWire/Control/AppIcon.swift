import Foundation

/// The icon of an app the shared Mac named, for a viewer that asked.
public struct AppIcon: WireMessage {
  static let kind: UInt8 = 47
  /// The most bytes an icon takes, as clock replies wait behind it on the lane. The largest of 113 apps' at 96 pixels
  /// a side was 14 KB.
  public static let longest = 16 * 1_024

  /// The ask whose answer named the app.
  public let ask: UInt32
  /// The app's place in that answer, from 0.
  public let app: UInt16
  /// The icon as a PNG; empty where there is none to send.
  public let png: Data

  /// Creates the answer, with no icon where it takes more than ``longest``.
  ///
  /// - Parameters:
  ///   - wanted: What it answers.
  ///   - png: The icon as a PNG; nil for none.
  public init(answering wanted: AppIconWanted, png: Data?) {
    ask = wanted.ask
    app = wanted.app
    self.png = png.flatMap { $0.count <= Self.longest ? $0 : nil } ?? Data()
  }

  var capacity: Int {
    Framing.headerSize + 4 + 2 + 2 + png.count
  }

  init(from reader: inout ByteReader) throws(WireError) {
    ask = try reader.u32()
    app = try reader.u16()
    let count = Int(try reader.u16())
    guard count <= Self.longest else {
      throw .unknownValue
    }
    png = try reader.bytes(count)
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(ask)
    writer.u16(app)
    writer.u16(UInt16(png.count))
    writer.bytes(png)
  }
}
