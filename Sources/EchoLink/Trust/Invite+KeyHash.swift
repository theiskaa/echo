import EchoWire

extension Invite {
  /// The shared Mac's key hash, which a dial with this invite pins, so only the Mac that showed the code answers.
  public var keyHash: KeyHash {
    KeyHash(bytes: key)
  }
}
