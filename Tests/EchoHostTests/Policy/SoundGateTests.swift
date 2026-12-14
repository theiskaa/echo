import EchoWire
import Testing

@testable import EchoHost

struct SoundGateTests {
  @Test("sound opens only for an ask, on a known unlocked screen, for a viewer let hear")
  func table() {
    #expect(SoundGate.verdict(asked: .local, locked: false, allowed: true) == .listen(.local))
    #expect(SoundGate.verdict(asked: nil, locked: false, allowed: true) == .off)
    #expect(SoundGate.verdict(asked: .local, locked: nil, allowed: true) == .wait)
    #expect(SoundGate.verdict(asked: .local, locked: true, allowed: true) == .denied)
    #expect(SoundGate.verdict(asked: .local, locked: false, allowed: false) == .denied)
  }

  @Test("an ask for none is off whatever else holds, so stopping never waits on the lock")
  func offAlways() {
    #expect(SoundGate.verdict(asked: nil, locked: nil, allowed: false) == .off)
  }
}
