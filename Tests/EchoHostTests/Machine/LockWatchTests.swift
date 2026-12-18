import EchoTestSupport
import Testing

@testable import EchoHost

struct LockWatchTests {
  // A watch over a session read as `session` says, and what it told, in turn.
  private static func watch(_ session: LockWatch.Session) -> (LockWatch, Recorder<Bool>) {
    let told = Recorder<Bool>()
    let watch = LockWatch(reading: { session }, { told.record($0) })
    return (watch, told)
  }

  @Test("a watch begun while another account is in front reads as locked, though its screen lock is off")
  func startsOffConsole() {
    let (watch, told) = Self.watch((locked: false, inFront: false))
    watch.stop()
    #expect(told.all == [true])
  }

  @Test("an unlock heard while another account is in front leaves this one locked, and one in front unlocks it")
  func unlockOffConsole() {
    let (away, awayTold) = Self.watch((locked: false, inFront: false))
    away.screenUnlocked()
    away.stop()
    #expect(awayTold.all == [true, true])
    let (here, hereTold) = Self.watch((locked: false, inFront: true))
    here.screenUnlocked()
    here.stop()
    #expect(hereTold.all == [false, false])
  }
}
