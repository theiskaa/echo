import EchoLink
import EchoWire
import Foundation

extension Invite {
  /// An invite as a Mac's code would carry it, the same each time, for tests.
  ///
  /// - Parameters:
  ///   - key: The key hash of the Mac that shows the code.
  ///   - secret: The byte its secret is made of.
  ///   - host: The Mac's `.local` host name, if it has one.
  ///   - route: The Mac's address in the tailnet, if it has one.
  /// - Returns: The invite.
  public static func sample(
    for key: KeyHash,
    secret: UInt8 = 1,
    host: String? = "studio.local",
    route: TailnetRoute? = nil
  ) -> Invite {
    let secret = Data(repeating: secret, count: 16)
    guard let invite = Invite(key: key.bytes, secret: secret, name: "Studio", host: host, route: route) else {
      fatalError("the sample invite can't be made")
    }
    return invite
  }
}
