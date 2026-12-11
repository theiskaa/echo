/// A message with a fixed layout: its kind, unique on its lane, and its fields in order.
protocol WireMessage: Sendable, Equatable {
  static var kind: UInt8 { get }
  /// The bytes to reserve when writing, so a large message is written into one buffer.
  var capacity: Int { get }

  init(from reader: inout ByteReader) throws(WireError)
  func write(to writer: inout ByteWriter)
}

extension WireMessage {
  var capacity: Int {
    64
  }
}

// A message that is one byte, one of an enum's cases: read and written as that byte.
extension WireMessage where Self: RawRepresentable, RawValue == UInt8 {
  init(from reader: inout ByteReader) throws(WireError) {
    guard let value = Self(rawValue: try reader.u8()) else {
      throw .unknownValue
    }
    self = value
  }

  func write(to writer: inout ByteWriter) {
    writer.u8(rawValue)
  }
}
