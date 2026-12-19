import Foundation

extension Invite {
  /// The invite's bytes, as the code carries them.
  var encoded: Data {
    var writer = ByteWriter(capacity: Self.longest)
    writer.u8(Self.version)
    writer.bytes(key)
    writer.bytes(secret)
    writer.text(name)
    writer.text(host ?? "")
    writer.u8(route == nil ? 0 : 1)
    route?.write(to: &writer)
    return writer.data
  }

  /// Reads an invite from a code's bytes.
  ///
  /// - Throws: ``WireError/otherVersion(_:)`` for an invite of another version, read only that far; another
  ///   ``WireError`` for bytes that aren't an invite.
  init(decoding bytes: Data) throws(WireError) {
    var reader = ByteReader(bytes)
    let version = try reader.u8()
    guard version == Self.version else {
      throw .otherVersion(UInt16(version))
    }
    let key = try reader.bytes(Self.keySize)
    let secret = try reader.bytes(Self.secretSize)
    let name = try reader.text()
    let host = try reader.text()
    let route: TailnetRoute? =
      switch try reader.u8() {
      case 0: nil
      case 1: try TailnetRoute(from: &reader)
      default: throw .unknownValue
      }
    try reader.finish()
    guard let invite = Invite(key: key, secret: secret, name: name, host: host.isEmpty ? nil : host, route: route)
    else {
      throw .unknownValue
    }
    self = invite
  }
}
