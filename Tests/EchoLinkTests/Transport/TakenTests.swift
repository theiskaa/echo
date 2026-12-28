import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoLink

struct TakenTests {
  @Test(
    "a stream no session reads is read to its end before it is kept, what it carried dropped",
    .timeLimit(.minutes(1))
  )
  func readToEnd() async {
    let reads = Atomic(0)
    await LinkListener.Taken.readToEnd(within: .seconds(1), pause: ManualClock.never) {
      reads.add(1, ordering: .relaxed).newValue == 3
    }
    #expect(reads.load(ordering: .relaxed) == 3)
  }

  @Test(
    "a stream no session reads is read for a second at most, however long the other Mac goes on sending",
    .timeLimit(.minutes(1))
  )
  func unreadLimit() async {
    let asked = Recorder<Duration>()
    await LinkListener.Taken.readToEnd(within: LinkListener.Taken.unreadLimit, pause: asked.record) {
      await Task.yield()
      return false
    }
    #expect(asked.all == [.seconds(1)])
  }

  @Test("a stream no session reads is read no further once a read fails", .timeLimit(.minutes(1)))
  func readFails() async {
    let reads = Atomic(0)
    await LinkListener.Taken.readToEnd(within: .seconds(1), pause: ManualClock.never) {
      _ = reads.add(1, ordering: .relaxed)
      throw LinkError.closed
    }
    #expect(reads.load(ordering: .relaxed) == 1)
  }
}
