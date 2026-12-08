import EchoLink

/// This iPad's key and the Macs it is paired with, both in its keychain: the key is made there the first time, and
/// neither leaves this iPad.
struct MobileContainer {
  let identity: Identity
  let store: PairedMacsStore

  /// Reads this iPad's key and paired Macs, making the key the first time.
  ///
  /// - Parameter name: The name its certificate carries.
  /// - Throws: ``LinkError/identityUnavailable`` when the keychain can't give or keep the key.
  init(name: String) throws(LinkError) {
    (identity, _) = try Identity.keychain(name: name)
    store = PairedMacsStore(keeping: .keychain(), seal: identity.seal)
  }

  /// This iPad with a key and paired Macs already made, as a test makes them.
  ///
  /// - Parameters:
  ///   - identity: Its certificate.
  ///   - store: Its paired Macs.
  init(identity: Identity, store: PairedMacsStore) {
    self.identity = identity
    self.store = store
  }
}
