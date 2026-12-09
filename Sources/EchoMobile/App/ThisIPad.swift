import EchoLink

/// This iPad's key and the Macs it is paired with, both in its keychain: the key is made there the first time, and
/// neither leaves this iPad.
struct ThisIPad {
  let identity: Identity
  let store: PairedMacsStore

  /// Reads this iPad's key and paired Macs, making the key the first time.
  ///
  /// - Parameter name: The name its certificate carries.
  /// - Returns: This iPad.
  /// - Throws: ``LinkError/identityUnavailable`` when the keychain can't give or keep the key.
  static func keychain(name: String) throws(LinkError) -> ThisIPad {
    let (identity, _) = try Identity.keychain(name: name)
    return ThisIPad(identity: identity, store: PairedMacsStore(keeping: .keychain(), seal: identity.seal))
  }
}
