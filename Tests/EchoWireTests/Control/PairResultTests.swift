import EchoWire
import Foundation
import Testing

struct PairResultTests {
  @Test("pair result is its flag alone, as every build of this version reads it")
  func bytes() {
    let allowed = ControlMessage.pairResult(PairResult(allowed: true))
    let declined = ControlMessage.pairResult(PairResult(allowed: false))
    #expect(allowed.encoded() == Data([1, 0, 0, 0, 6, 1]))
    #expect(declined.encoded() == Data([1, 0, 0, 0, 6, 0]))
  }

  @Test("a pair result with a byte after its flag is refused, so why an invite is spent is a message of its own")
  func leftover() {
    #expect(throws: WireError.leftover(1)) {
      try ControlMessage.decode(kind: 6, body: Data([0, 1]))
    }
  }
}
