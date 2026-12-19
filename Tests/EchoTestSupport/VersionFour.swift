import Foundation

/// The first message each way of version 4 of the wire, as its builds wrote and read them, from its description
/// alone, so a test can play an installed version 4 Mac or device against this build without this build's codec. It
/// reads strictly, as those builds did: the five bytes of the header, `ECHO` and the version, and, only when that is 4,
/// the name, the paired flag of a welcome, and nothing after them.
public enum VersionFour {
  /// What a version 4 build made of a first message.
  public enum Heard: Equatable, Sendable {
    /// A hello, with the viewer's name.
    case hello(String)
    /// A welcome, with the shared Mac's name and whether the two are paired.
    case welcome(String, paired: Bool)
    /// A first message of another version, read only as far as its version: a version 4 build says whether the other
    /// side is newer or older, and so which to update.
    case otherVersion(UInt16)
  }

  /// A version 4 build couldn't read the bytes as a first message.
  public struct Unreadable: Error, Equatable {
    /// The refusal.
    public init() {}
  }

  /// The version these messages carry.
  public static let version: UInt16 = 4

  /// A version 4 hello, framed: version 4 says no kind of device.
  ///
  /// - Parameter name: The viewer's name.
  /// - Returns: The bytes as a version 4 viewer sends them.
  public static func hello(name: String) -> Data {
    framed(kind: 1, body: start + text(name))
  }

  /// A version 4 welcome, framed.
  ///
  /// - Parameters:
  ///   - name: The shared Mac's name.
  ///   - paired: Whether the two are paired.
  /// - Returns: The bytes as a version 4 shared Mac sends them.
  public static func welcome(name: String, paired: Bool) -> Data {
    framed(kind: 2, body: start + text(name) + [paired ? 1 : 0])
  }

  /// Reads a framed first message as a version 4 build did.
  ///
  /// - Parameter message: The message's bytes, header and all.
  /// - Returns: What it made of them.
  /// - Throws: ``Unreadable`` when a version 4 build would refuse them.
  public static func read(_ message: Data) throws(Unreadable) -> Heard {
    let bytes = [UInt8](message)
    guard bytes.count >= 5, number(bytes[0..<4]) == bytes.count - 5, bytes[4] == 1 || bytes[4] == 2 else {
      throw Unreadable()
    }
    let body = Array(bytes[5...])
    guard body.count >= 6, Array(body[0..<4]) == Array("ECHO".utf8) else {
      throw Unreadable()
    }
    let found = UInt16(body[4]) | UInt16(body[5]) << 8
    guard found == version else {
      return .otherVersion(found)
    }
    guard body.count >= 7, body.count >= 7 + Int(body[6]) else {
      throw Unreadable()
    }
    let end = 7 + Int(body[6])
    guard let name = String(bytes: body[7..<end], encoding: .utf8) else {
      throw Unreadable()
    }
    let rest = body[end...]
    switch (bytes[4], rest.count, rest.first) {
    case (1, 0, _):
      return .hello(name)
    case (2, 1, .some(let flag)) where flag <= 1:
      return .welcome(name, paired: flag == 1)
    default:
      throw Unreadable()
    }
  }

  private static let start = Array("ECHO".utf8) + [UInt8(version & 0xFF), UInt8(version >> 8)]

  private static func text(_ string: String) -> [UInt8] {
    let bytes = Array(string.utf8)
    return [UInt8(bytes.count)] + bytes
  }

  private static func framed(kind: UInt8, body: [UInt8]) -> Data {
    let length = UInt32(body.count)
    return Data([0, 8, 16, 24].map { UInt8(truncatingIfNeeded: length >> $0) } + [kind] + body)
  }

  private static func number(_ bytes: ArraySlice<UInt8>) -> Int {
    bytes.reversed()
      .reduce(0) { $0 << 8 | Int($1) }
  }
}
