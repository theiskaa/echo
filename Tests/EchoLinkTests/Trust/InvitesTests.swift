import CryptoKit
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoLink

struct InvitesTests {
  private let mac = KeyHash.sample("host")
  private let viewer = KeyHash.sample("viewer")
  private let first = Data(repeating: 1, count: 16)
  private let second = Data(repeating: 2, count: 16)

  @Test("an invite is good for a minute from when it first shows, and no longer")
  func aMinute() {
    var invites = Invites()
    invites.show(first, at: .seconds(10))
    #expect(check(invites, first, at: .seconds(10)) == nil)
    #expect(check(invites, first, at: .seconds(70) - .milliseconds(1)) == nil)
    #expect(check(invites, first, at: .seconds(70)) == .ranOut)
    #expect(invites.spend(proof(first), mac: mac, viewer: viewer, at: .seconds(70)) == .ranOut)
  }

  @Test("the device that used an invite may use it again until its minute ends, as one that left Echo while asked does")
  func usedAgain() {
    var invites = Invites()
    invites.show(first, at: .zero)
    #expect(invites.spend(proof(first), mac: mac, viewer: viewer, at: .seconds(5)) == nil)
    #expect(invites.spend(proof(first), mac: mac, viewer: viewer, at: .seconds(6)) == nil)
    #expect(check(invites, first, at: .seconds(59)) == nil)
    #expect(check(invites, first, at: .seconds(60)) == .ranOut)
  }

  @Test("an invite is good for one device: to another it reads as used, also after a new one shows")
  func usedToAnother() {
    var invites = Invites()
    invites.show(first, at: .zero)
    #expect(invites.spend(proof(first), mac: mac, viewer: viewer, at: .seconds(5)) == nil)
    invites.show(second, at: .seconds(30))
    let other = KeyHash.sample("another viewer")
    let proof = InviteProof.make(with: SymmetricKey(data: first), mac: mac, viewer: other)
    #expect(invites.check(proof, mac: mac, viewer: other, at: .seconds(31)) == .used)
  }

  @Test("using one invite ends every other")
  func endsTheOthers() {
    var invites = Invites()
    invites.show(first, at: .zero)
    invites.show(second, at: .seconds(30))
    #expect(invites.spend(proof(second), mac: mac, viewer: viewer, at: .seconds(31)) == nil)
    #expect(check(invites, first, at: .seconds(32)) == .ranOut)
  }

  @Test("an invite shown before the newest is still good for its own minute")
  func twoGood() {
    var invites = Invites()
    invites.show(first, at: .zero)
    invites.show(second, at: .seconds(30))
    #expect(check(invites, first, at: .seconds(59)) == nil)
    #expect(check(invites, first, at: .seconds(60)) == .ranOut)
    #expect(check(invites, second, at: .seconds(89)) == nil)
  }

  @Test("checking a proof uses nothing")
  func checkKeeps() {
    var invites = Invites()
    invites.show(first, at: .zero)
    #expect(check(invites, first, at: .seconds(1)) == nil)
    #expect(check(invites, first, at: .seconds(2)) == nil)
    #expect(invites.spend(proof(first), mac: mac, viewer: viewer, at: .seconds(3)) == nil)
  }

  @Test("no invite is good after they all end, and a used one's secret is held no longer")
  func ended() {
    var invites = Invites()
    invites.show(first, at: .zero)
    invites.show(second, at: .seconds(30))
    invites.end()
    #expect(check(invites, first, at: .seconds(31)) == .ranOut)
    #expect(check(invites, second, at: .seconds(31)) == .ranOut)
    invites.show(first, at: .seconds(40))
    #expect(invites.spend(proof(first), mac: mac, viewer: viewer, at: .seconds(41)) == nil)
    invites.end()
    #expect(check(invites, first, at: .seconds(42)) == .ranOut)
  }

  @Test("a proof made for another viewer's key, another Mac's, or with a secret never shown, reads as ran out")
  func notForThese() {
    var invites = Invites()
    invites.show(first, at: .zero)
    let other = KeyHash.sample("another")
    #expect(invites.check(proof(first), mac: mac, viewer: other, at: .seconds(1)) == .ranOut)
    #expect(invites.check(proof(first), mac: other, viewer: viewer, at: .seconds(1)) == .ranOut)
    #expect(check(invites, second, at: .seconds(1)) == .ranOut)
  }

  @Test("nothing that describes or dumps the invites held shows a secret")
  func secretStaysOut() {
    var invites = Invites()
    invites.show(Data(repeating: 171, count: 16), at: .zero)
    var text = String(reflecting: invites)
    dump(invites, to: &text)
    // Only as a number of its own: a memory address in the text may hold the same digits.
    #expect(!text.contains(/\b171\b/))
  }

  private func proof(_ secret: Data) -> PairingBytes {
    InviteProof.make(with: SymmetricKey(data: secret), mac: mac, viewer: viewer)
  }

  private func check(_ invites: Invites, _ secret: Data, at now: Duration) -> InviteSpent? {
    invites.check(proof(secret), mac: mac, viewer: viewer, at: now)
  }
}
