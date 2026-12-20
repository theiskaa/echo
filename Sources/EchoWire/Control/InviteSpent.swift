/// Why the shared Mac takes up no pairing for a viewer's proof: it matches no invite the Mac holds good.
public enum InviteSpent: UInt8, WireMessage {
  /// Another proof for the same invite came first.
  case used = 1
  /// The invite ran out, or the shared Mac never showed it.
  case ranOut = 2

  static let kind: UInt8 = 26
}
