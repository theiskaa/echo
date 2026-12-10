import CryptoKit
import EchoLink
import Foundation

extension KeyHash {
  /// A key that stands for the device named, the same each time, for tests.
  ///
  /// - Parameter name: The device's name.
  /// - Returns: The key.
  public static func sample(_ name: String) -> KeyHash {
    KeyHash(bytes: Data(SHA256.hash(data: Data(name.utf8))))
  }
}
