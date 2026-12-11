import EchoLink

/// This device's key and the Macs it is paired with, both in its keychain: the key is made there the first time, and
/// neither leaves the device.
struct ThisDevice {
  let identity: Identity
  let store: PairedMacsStore

  /// Reads this device's key and paired Macs, making the key the first time.
  ///
  /// - Parameter name: The name its certificate carries.
  /// - Returns: This device.
  /// - Throws: ``LinkError/identityUnavailable`` when the keychain can't give or keep the key.
  static func keychain(name: String) throws(LinkError) -> ThisDevice {
    let (identity, _) = try Identity.keychain(name: name)
    return ThisDevice(identity: identity, store: PairedMacsStore(keeping: .keychain(), seal: identity.seal))
  }
}
