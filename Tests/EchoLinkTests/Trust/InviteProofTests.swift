import CryptoKit
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct InviteProofTests {
  private let mac = KeyHash.sample("host")
  private let viewer = KeyHash.sample("viewer")
  private let secret = SymmetricKey(data: Data(repeating: 1, count: 16))

  @Test("the proof is HMAC-SHA256, keyed with the secret, over echo invite v1, the Mac's key hash, then the viewer's")
  func knownAnswer() {
    let proof = InviteProof.make(
      with: SymmetricKey(data: Data(32..<48)),
      mac: KeyHash(bytes: Data(0..<32)),
      viewer: KeyHash(bytes: Data(32..<64))
    )
    let hex = proof.data
      .map { String(format: "%02x", $0) }
      .joined()
    #expect(hex == "4fe63549d00651b586eb854adfb89c2a26c143868318bf4837b79d09be2a4afd")
  }

  @Test("a proof matches only the secret and the two keys it was made for: not another Mac's, nor another device's")
  func bound() {
    let proof = InviteProof.make(with: secret, mac: mac, viewer: viewer)
    let other = KeyHash.sample("another")
    let otherSecret = SymmetricKey(data: Data(repeating: 2, count: 16))
    #expect(InviteProof.matches(proof, secret: secret, mac: mac, viewer: viewer))
    #expect(!InviteProof.matches(proof, secret: secret, mac: mac, viewer: other))
    #expect(!InviteProof.matches(proof, secret: secret, mac: other, viewer: viewer))
    #expect(!InviteProof.matches(proof, secret: secret, mac: viewer, viewer: mac))
    #expect(!InviteProof.matches(proof, secret: otherSecret, mac: mac, viewer: viewer))
  }

  @Test("a proof one bit off matches nothing, whichever byte it is in")
  func oneBitOff() {
    let proof = InviteProof.make(with: secret, mac: mac, viewer: viewer)
    for index in 0..<32 {
      let changed = PairingBytes(InlineArray { proof.data[proof.data.startIndex + $0] ^ ($0 == index ? 1 : 0) })
      #expect(!InviteProof.matches(changed, secret: secret, mac: mac, viewer: viewer))
    }
  }
}
