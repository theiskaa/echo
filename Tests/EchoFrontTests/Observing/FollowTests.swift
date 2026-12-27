import EchoTestSupport
import Observation
import Testing

@testable import EchoFront

@MainActor
@Suite(.timeLimit(.minutes(1)))
struct FollowTests {
  @Observable
  @MainActor
  final class Count {
    var value = 1
  }

  private let count = Count()
  private let applied = Told<Int>()

  @Test("what is followed is applied before the follow returns, and changes made in one turn are applied once")
  func onceForEachTurn() async {
    let following = follow { [count] in
      count.value
    } apply: { [applied] in
      applied.record($0)
    }
    #expect(applied.all == [1])
    for (applies, turn) in [[2, 3], [4, 5]].enumerated() {
      for value in turn {
        count.value = value
      }
      await applied.until { [applied] in applied.all.count > applies + 1 }
    }
    #expect(applied.all == [1, 3, 5])
    following.stop()
  }

  @Test("nothing is applied once the following stops, not even a change made just before")
  func stopped() async {
    let stopping = follow { [count] in
      count.value
    } apply: { [applied] in
      applied.record($0)
    }
    let others = Told<Int>()
    let other = follow { [count] in
      count.value
    } apply: {
      others.record($0)
    }
    count.value = 2
    stopping.stop()
    await others.until { others.last == 2 }
    // A turn more, so one owed for the change before the stop has had its own.
    count.value = 3
    await others.until { others.last == 3 }
    #expect(applied.all == [1])
    other.stop()
  }

  @Test("a change that applying makes itself is followed too")
  func changedByApplying() async {
    let following = follow { [count] in
      count.value
    } apply: { [count, applied] value in
      applied.record(value)
      if value == 1 {
        count.value = 2
      }
    }
    await applied.until { [applied] in applied.last == 2 }
    #expect(applied.all == [1, 2])
    following.stop()
  }
}
