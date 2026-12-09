import EchoLink
import Security

extension Identity {
  /// A new identity over a fresh key that lives only in memory, for tests.
  ///
  /// - Parameter name: The name its certificate carries.
  /// - Returns: The identity.
  public static func sample(_ name: String) -> Identity {
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    guard let key = SecKeyCreateRandomKey(attributes as CFDictionary, nil),
      let identity = Identity(privateKey: key, name: name, counter: .unsaved())
    else {
      fatalError("this Mac can't make a P-256 key")
    }
    return identity
  }
}
