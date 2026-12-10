/// How far apart the viewer's clock probes come from now on, as when its device saves its radio while nothing
/// happens. A viewer may say it at any time; the newest stands, and every session starts at ``fastest``. While the
/// newest is slower than that, the shared Mac sends no clock probes of its own unless a transfer's bytes are going.
public struct Beat: WireMessage {
  static let kind: UInt8 = 14

  /// The beat every session starts at, and the fastest there is, in milliseconds.
  public static let fastest: UInt16 = 50
  /// The slowest beat, in milliseconds.
  public static let slowest: UInt16 = 60_000

  /// The milliseconds between two of the viewer's clock probes.
  public let every: UInt16

  /// Creates a beat; nil for one faster than ``fastest`` or slower than ``slowest``.
  ///
  /// - Parameter every: The milliseconds between two of the viewer's clock probes.
  public init?(every: UInt16) {
    guard every >= Self.fastest, every <= Self.slowest else {
      return nil
    }
    self.every = every
  }

  init(from reader: inout ByteReader) throws(WireError) {
    guard let beat = Beat(every: try reader.u16()) else {
      throw .unknownValue
    }
    self = beat
  }

  func write(to writer: inout ByteWriter) {
    writer.u16(every)
  }
}
