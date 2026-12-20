import Foundation

/// A message that carries a slice of a file's bytes and nothing else, between one and ``FileData/longest`` of them:
/// the bound and the codec are kept once, so no kind's limit changes alone.
protocol FileBytes: WireMessage {
  /// The bytes.
  var bytes: Data { get }

  /// The message of bytes already within the bound.
  init(within bytes: Data)
}

extension FileBytes {
  var capacity: Int {
    Framing.headerSize + bytes.count
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let bytes = reader.rest()
    guard Self.isAllowed(bytes.count) else {
      throw .unknownValue
    }
    self.init(within: bytes)
  }

  func write(to writer: inout ByteWriter) {
    writer.bytes(bytes)
  }

  /// Whether a slice of this many bytes may go: one at least, and no more than ``FileData/longest``.
  static func isAllowed(_ count: Int) -> Bool {
    count > 0 && count <= FileData.longest
  }
}
