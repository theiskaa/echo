import EchoWire
import Testing

@testable import EchoHost

struct SoundGateTests {
  @Test("sound opens only for an ask, on a known unlocked screen, a viewer let hear, and a link with datagrams")
  func table() {
    #expect(SoundGate.verdict(asked: .local, locked: false, allowed: true, carries: true) == .listen(.local))
    #expect(SoundGate.verdict(asked: nil, locked: false, allowed: true, carries: true) == .off)
    #expect(SoundGate.verdict(asked: .local, locked: nil, allowed: true, carries: true) == .wait)
    #expect(SoundGate.verdict(asked: .local, locked: true, allowed: true, carries: true) == .denied)
    #expect(SoundGate.verdict(asked: .local, locked: false, allowed: false, carries: true) == .denied)
    #expect(SoundGate.verdict(asked: .local, locked: false, allowed: true, carries: false) == .unavailable)
  }

  @Test("an ask for none is off whatever else holds, so stopping never waits on the lock")
  func offAlways() {
    #expect(SoundGate.verdict(asked: nil, locked: nil, allowed: false, carries: false) == .off)
  }
}
