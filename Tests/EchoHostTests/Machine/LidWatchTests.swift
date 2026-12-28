import EchoTestSupport
import Synchronization
import Testing

@testable import EchoHost

struct LidWatchTests {
  private static let open = LidState(lidClosed: false, otherDisplay: false, onPower: false, sleepOff: false)
  private static let closed = LidState(lidClosed: true, otherDisplay: false, onPower: false, sleepOff: false)

  @Test("a watch tells how the lid stands as it begins, then each change once, however often it is read")
  func tellsChangesAlone() {
    let lid = Mutex(Self.open)
    let told = Recorder<Bool>()
    let watch = LidWatch(reading: { lid.withLock { $0 } }, { told.record($0) })
    #expect(told.all == [false])
    watch.check()
    #expect(told.all == [false])
    lid.withLock { $0 = Self.closed }
    watch.check()
    watch.check()
    #expect(told.all == [false, true])
    watch.stop()
  }

  @Test("a watch that stopped is let go")
  func letGo() {
    weak var left: LidWatch?
    do {
      let watch = LidWatch(reading: { Self.open }, { _ in })
      left = watch
      watch.stop()
    }
    #expect(left == nil)
  }
}
