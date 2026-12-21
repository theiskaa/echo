import EchoTestSupport
import Testing

@testable import EchoHost

struct LockWatchTests {
  // A watch over a session read as `session` says, and what it told, in turn.
  private static func watch(_ session: LockWatch.Session) -> (LockWatch, Recorder<ScreenLock>) {
    let told = Recorder<ScreenLock>()
    let watch = LockWatch(reading: { session }, { told.record($0) })
    return (watch, told)
  }

  @Test("a watch begun while another account is in front reads as away, though its screen lock is off")
  func startsOffConsole() {
    let (watch, told) = Self.watch((locked: false, inFront: false))
    watch.stop()
    #expect(told.all == [.away])
  }

  @Test("a lock heard with this account in front is its own lock screen, and with another in front is away")
  func lockScreenIsOwnOnlyInFront() {
    let (here, hereTold) = Self.watch((locked: true, inFront: true))
    here.screenLocked()
    here.stop()
    #expect(hereTold.all == [.locked, .locked])
    let (away, awayTold) = Self.watch((locked: true, inFront: false))
    away.screenLocked()
    away.stop()
    #expect(awayTold.all == [.away, .away])
  }

  @Test("an unlock heard while another account is in front leaves this one locked, and one in front unlocks it")
  func unlockOffConsole() {
    let (away, awayTold) = Self.watch((locked: false, inFront: false))
    away.screenUnlocked()
    away.stop()
    #expect(awayTold.all == [.away, .away])
    let (here, hereTold) = Self.watch((locked: false, inFront: true))
    here.screenUnlocked()
    here.stop()
    #expect(hereTold.all == [.unlocked, .unlocked])
  }
}
