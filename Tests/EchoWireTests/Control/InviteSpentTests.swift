import EchoWire
import Foundation
import Testing

struct InviteSpentTests {
  @Test("reason 1 reads as used and 2 as ran out")
  func reasons() throws {
    #expect(try ControlMessage.decode(kind: 26, body: Data([1])) == .inviteSpent(.used))
    #expect(try ControlMessage.decode(kind: 26, body: Data([2])) == .inviteSpent(.ranOut))
  }

  @Test("a reason of 0 or 3 is refused", arguments: [UInt8(0), 3])
  func undefined(_ reason: UInt8) {
    #expect(throws: WireError.unknownValue) {
      try ControlMessage.decode(kind: 26, body: Data([reason]))
    }
  }

  @Test("only the viewer sends a proof, and only the shared Mac says an invite is spent")
  func senders() {
    let proof = ControlMessage.pairInvite(PairInvite(proof: PairingBytes(InlineArray(repeating: 0))))
    #expect(proof.sender == .viewer)
    #expect(ControlMessage.inviteSpent(.used).sender == .sharedMac)
  }
}
