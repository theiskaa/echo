import EchoTestSupport
import Testing

@testable import EchoLink

struct DoorwayTests {
  @Test("past its room, the connection that has waited longest is turned away, never one already let in")
  func oldestTurnedAway() {
    let doorway = Doorway(room: 2, now: { .zero }, admit: { _ in })
    let turned = Recorder<Int>()
    let first = doorway.enter { turned.record(1) }
    _ = doorway.enter { turned.record(2) }
    doorway.letIn(first)
    _ = doorway.enter { turned.record(3) }
    #expect(turned.all.isEmpty)
    _ = doorway.enter { turned.record(4) }
    #expect(turned.all == [2])
    _ = doorway.enter { turned.record(5) }
    #expect(turned.all == [2, 3])
  }

  @Test("the listener is told the places left as connections that were never let in leave or are turned away")
  func counted() {
    let told = Recorder<Int>()
    let pace = DoorPace(room: 4, every: .seconds(1))
    let doorway = Doorway(room: 2, pace: pace, now: { .zero }, admit: told.record)
    let first = doorway.enter {}
    let second = doorway.enter {}
    doorway.letIn(first)
    // Let in: its leaving costs nothing.
    doorway.leave(first)
    // Never let in: it takes a place.
    doorway.leave(second)
    let third = doorway.enter {}
    _ = doorway.enter {}
    // The third is turned away for this one, and takes a place too; its leaving after that changes nothing.
    _ = doorway.enter {}
    doorway.leave(third)
    #expect(told.all == [4, 4, 3, 3, 3, 2])
  }

  @Test("a door with no place left opens again as each comes back, and then waits for nothing more")
  func reopens() async {
    let clock = ManualClock()
    let (told, tell) = AsyncStream<Int>.makeStream()
    let (waits, wait) = AsyncStream<Duration>.makeStream()
    let pace = DoorPace(room: 2, every: .seconds(1))
    let doorway = Doorway(pace: pace, now: clock.elapsed()) { tell.yield($0) }
    // The time asked for is up when the test says so, after it moved the clock.
    let up = Ending()
    let reopening = Task {
      await doorway.reopening { duration in
        wait.yield(duration)
        await up.wait()
        try Task.checkCancellation()
      }
    }
    var counts = told.makeAsyncIterator()
    var asked = waits.makeAsyncIterator()
    let first = doorway.enter {}
    doorway.leave(first)
    let second = doorway.enter {}
    doorway.leave(second)
    #expect(await counts.next() == 2)
    #expect(await counts.next() == 1)
    #expect(await counts.next() == 1)
    #expect(await counts.next() == 0)
    #expect(await asked.next() == .seconds(1))
    clock.advance(by: .seconds(1))
    up.finish()
    #expect(await counts.next() == 1)
    reopening.cancel()
    await reopening.value
  }
}
