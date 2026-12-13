import Foundation

/// What the code a shared Mac shows carries, for a viewer that reads it with its camera: the Mac's key hash, a secret
/// good once for a minute, the Mac's name, and where to dial it. It is drawn and read, never sent on a lane.
public struct Invite: Equatable, Sendable {
  /// The invite's version: a reader takes this one alone, and tells a later one apart to say Echo needs an update.
  public static let version: UInt8 = 1
  static let keySize = 32
  static let secretSize = 16
  static let prefix = "ECHO "
  /// The longest line a code holds: at level Q, which leaves room for Echo's mark in its middle, a QR code of version
  /// 13 in byte mode, 69 modules a side, which a phone still reads off a screen at arm's length.
  public static let longestText = 213
  // What the line leaves for the invite: base64url writes three bytes as four characters.
  static let longest = (longestText - prefix.utf8.count) / 4 * 3
  // The version, the key, the secret, and the bytes that count the name, the host and the routes.
  private static let fixed = 1 + keySize + secretSize + 3
  private static let local = Array(".local".utf8)
  private static let labelLength = 1...63
  private static let labelCharacters = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-".utf8)

  /// The shared Mac's key hash, which a dial with this invite pins: 32 bytes.
  public let key: Data
  /// What proves a viewer saw the code: 16 random bytes, never sent as they are.
  public let secret: Data
  /// The shared Mac's name, cut to what the code has room for.
  public let name: String
  /// The shared Mac's `.local` host name, or nil when it has none.
  public let host: String?
  /// The shared Mac's one address in the tailnet, or nil when it has none.
  public let route: TailnetRoute?

  /// Creates an invite; nil for a key that isn't 32 bytes, a secret that isn't 16, a host that isn't one label and
  /// `.local`, or a route that is a name. The name is cut at a character boundary so the code's line fits; nothing
  /// else is.
  ///
  /// - Parameters:
  ///   - key: The shared Mac's key hash.
  ///   - secret: 16 random bytes.
  ///   - name: The shared Mac's name.
  ///   - host: Its `.local` host name, if it has one.
  ///   - route: Its address in the tailnet, if it has one.
  public init?(key: Data, secret: Data, name: String, host: String?, route: TailnetRoute?) {
    guard key.count == Self.keySize, secret.count == Self.secretSize, host.map(Self.isLocal) ?? true,
      route?.kind != .name
    else {
      return nil
    }
    let room = Self.longest - Self.fixed - (host?.utf8.count ?? 0) - (route.map { 1 + $0.bytes.count } ?? 0)
    var fitted = WireText.fitted(name)
    while fitted.utf8.count > room {
      fitted.removeLast()
    }
    self.key = key
    self.secret = secret
    self.name = fitted
    self.host = host
    self.route = route
  }

  // One DNS label, then `.local`: a name only this network answers, so a code can't send a viewer anywhere else.
  private static func isLocal(_ host: String) -> Bool {
    let bytes = Array(host.utf8)
    let label = bytes.dropLast(local.count)
    let hyphen = UInt8(ascii: "-")
    return bytes.suffix(local.count) == local[...] && labelLength.contains(label.count) && label.first != hyphen
      && label.last != hyphen && label.allSatisfy(labelCharacters.contains)
  }
}
