import EchoWire
import Testing

@testable import EchoHost

struct SoundGateTests {
  @Test("sound opens only for an ask, on a known unlocked screen, for a viewer let hear")
  func table() {
    #expect(SoundGate.verdict(asked: .local, locked: false, leave: true) == .listen(.local))
    #expect(SoundGate.verdict(asked: nil, locked: false, leave: true) == .off)
    #expect(SoundGate.verdict(asked: .local, locked: nil, leave: true) == .wait)
    #expect(SoundGate.verdict(asked: .local, locked: true, leave: true) == .denied)
    #expect(SoundGate.verdict(asked: .local, locked: false, leave: false) == .denied)
  }

  @Test("a viewer the person here hasn't answered for has them asked, only on a known unlocked screen")
  func askedFirst() {
    #expect(SoundGate.verdict(asked: .local, locked: false, leave: nil) == .ask)
    #expect(SoundGate.verdict(asked: .local, locked: true, leave: nil) == .denied)
    #expect(SoundGate.verdict(asked: .local, locked: nil, leave: nil) == .wait)
  }

  @Test("an ask for none is off whatever else holds, so stopping never waits on the lock")
  func offAlways() {
    #expect(SoundGate.verdict(asked: nil, locked: nil, leave: false) == .off)
    #expect(SoundGate.verdict(asked: nil, locked: nil, leave: nil) == .off)
  }
}
