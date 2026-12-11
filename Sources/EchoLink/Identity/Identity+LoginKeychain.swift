#if os(macOS)
  import Foundation
  import Security

  // The login keychain, which a Mac's key was kept in before the data protection keychain: what is left there.
  extension Identity {
    // Whether a list of paired Macs was saved in `place`; a serial that can't be read counts, so the person hears why
    // Macs paired before no longer connect.
    static func savedList(in place: KeychainPlace) -> Bool {
      let counter = SealCounter.keychain(in: place)
      return counter.read() != 0
    }

    // The login keychain's key, list and serial, once the data protection keychain holds new ones: left there, another
    // program could still use the old key's name.
    static func forgetLogin() {
      // Named as the login keychain's, so it can never reach the new key of the same tag in the data protection one.
      let key: [CFString: Any] = [
        kSecClass: kSecClassKey,
        kSecAttrApplicationTag: tag,
        kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom,
        kSecUseDataProtectionKeychain: false,
      ]
      let status = SecItemDelete(key as CFDictionary)
      if status != errSecSuccess, status != errSecItemNotFound {
        Log.trust.error("The login keychain's old key wasn't deleted: \(status, privacy: .public)")
      }
      SealCounter.forget(in: .login)
      ListKeeping.forget(in: .login)
    }
  }
#endif
