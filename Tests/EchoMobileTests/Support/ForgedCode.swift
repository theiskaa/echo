import EchoLink
import EchoWire
import Foundation

/// A code's line as someone other than Echo could write it, with any host and route in it, which Echo's own invite
/// can't be made with.
enum ForgedCode {
  /// The line of a code naming `host` and holding `route`'s bytes after it: a zero for no route, else a one and the
  /// route as a message writes it.
  ///
  /// - Parameters:
  ///   - key: The key the code says its Mac has.
  ///   - host: The host it names.
  ///   - route: The bytes after the host.
  /// - Returns: The line.
  static func line(for key: KeyHash, host: String, route: [UInt8] = [0]) -> String {
    line(for: key, rest: [6] + Array("Studio".utf8) + [UInt8(host.utf8.count)] + Array(host.utf8) + route)
  }

  /// The line of a code whose invite holds `rest` after its version, key and secret.
  ///
  /// - Parameters:
  ///   - key: The key the code says its Mac has.
  ///   - version: The invite's version.
  ///   - rest: The bytes after the secret.
  /// - Returns: The line.
  static func line(for key: KeyHash, version: UInt8 = Invite.version, rest: [UInt8]) -> String {
    let bytes = Data([version]) + key.bytes + Data(repeating: 1, count: 16) + Data(rest)
    let base64 = bytes.base64EncodedString()
      .replacing("+", with: "-")
      .replacing("/", with: "_")
      .replacing("=", with: "")
    return "ECHO " + base64
  }
}
