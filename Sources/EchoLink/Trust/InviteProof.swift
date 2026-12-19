import CryptoKit
import EchoWire
import Foundation

/// What a viewer sends in place of an invite's secret: an HMAC keyed with it over both key hashes, as the handshake
/// proved them. A proof carried to another Mac, or sent by another device, matches nothing.
enum InviteProof {
  private static let label = Data("echo invite v1".utf8)

  /// The proof a viewer sends.
  ///
  /// - Parameters:
  ///   - secret: The invite's secret.
  ///   - mac: The shared Mac's key hash.
  ///   - viewer: The viewer's key hash.
  /// - Returns: The proof.
  static func make(with secret: SymmetricKey, mac: KeyHash, viewer: KeyHash) -> PairingBytes {
    let code = Array(HMAC<SHA256>.authenticationCode(for: signed(mac, viewer), using: secret))
    return PairingBytes(InlineArray { code[$0] })
  }

  /// Whether a proof was made with this secret for these two keys, compared in constant time.
  ///
  /// - Parameters:
  ///   - proof: The proof received.
  ///   - secret: An invite's secret.
  ///   - mac: The shared Mac's key hash.
  ///   - viewer: The key hash of the viewer that sent it.
  /// - Returns: Whether it matches.
  static func matches(_ proof: PairingBytes, secret: SymmetricKey, mac: KeyHash, viewer: KeyHash) -> Bool {
    HMAC<SHA256>.isValidAuthenticationCode(proof.data, authenticating: signed(mac, viewer), using: secret)
  }

  private static func signed(_ mac: KeyHash, _ viewer: KeyHash) -> Data {
    label + mac.bytes + viewer.bytes
  }
}
