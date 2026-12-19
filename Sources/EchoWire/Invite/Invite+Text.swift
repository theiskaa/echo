import Foundation

extension Invite {
  /// The one line the code holds: `ECHO`, a space, and the invite in base64url with no padding. It is no link, and
  /// holds no colon, so nothing but Echo's own scanner does anything with it.
  public var text: String {
    let base64 = encoded.base64EncodedString()
      .replacing("+", with: "-")
      .replacing("/", with: "_")
      .replacing("=", with: "")
    return Self.prefix + base64
  }

  /// Reads the line a code holds.
  ///
  /// - Parameter text: What a scanner read.
  /// - Throws: ``WireError/notEcho`` for text that isn't an Echo code's line, ``WireError/otherVersion(_:)`` for an
  ///   invite of another version, and another ``WireError`` for an invite that doesn't read.
  public init(text: String) throws(WireError) {
    let line = Array(text.utf8)
    let prefix = Array(Self.prefix.utf8)
    guard line.count <= Self.longestText, line.starts(with: prefix) else {
      throw .notEcho
    }
    // Foundation reads only the usual alphabet, padded, so a line that holds its characters isn't a code's.
    var base64 = Data()
    for byte in line.dropFirst(prefix.count) {
      switch byte {
      case UInt8(ascii: "-"): base64.append(UInt8(ascii: "+"))
      case UInt8(ascii: "_"): base64.append(UInt8(ascii: "/"))
      case UInt8(ascii: "+"), UInt8(ascii: "/"), UInt8(ascii: "="): throw .notEcho
      default: base64.append(byte)
      }
    }
    base64.append(Data(repeating: UInt8(ascii: "="), count: (4 - base64.count % 4) % 4))
    guard let bytes = Data(base64Encoded: base64) else {
      throw .notEcho
    }
    try self.init(decoding: bytes)
  }
}
