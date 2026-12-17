import EchoTestSupport
import Security
import Synchronization

@testable import EchoLink

extension TestSeal {
  /// A new seal whose newest serial, kept in memory, can be read only while `readable` says, as a Keychain that
  /// can't always.
  static func make(readable: @escaping @Sendable () -> Bool) -> Seal {
    let serial = Mutex<UInt64>(0)
    let counter = SealCounter(
      read: { readable() ? serial.withLock { $0 } : nil },
      write: { new in serial.withLock { $0 = new } }
    )
    let attributes: [CFString: Any] = [kSecAttrKeyType: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeySizeInBits: 256]
    guard let key = SecKeyCreateRandomKey(attributes as CFDictionary, nil),
      let seal = Seal(privateKey: key, counter: counter)
    else {
      fatalError("this Mac can't make a P-256 key")
    }
    return seal
  }
}
