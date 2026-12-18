import Dispatch
import EchoLink
import EchoTestClock
import EchoTestSupport
import Foundation
import Testing

@testable import EchoFront

/// How a visit left lets go of the folder its brought files arrived in.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitDrainTests {
  private let clock = ManualClock()

  @Test("a visit left clears its folder away from the main thread, and still counts as ending until it is cleared")
  func folderClearedOffMain() async throws {
    // Whether each clear ran on the main thread; one that didn't waits there until the test lets it return.
    let cleared = Told<Bool>()
    let held = DispatchSemaphore(value: 0)
    let folder = ArrivalFolder(
      room: { .max },
      arrival: { nil },
      keep: { KeptItems(moved: $0) },
      reveal: { _ in },
      clear: {
        let onMain = Thread.isMainThread
        cleared.record(onMain)
        if !onMain {
          held.wait()
        }
      }
    )
    let recorded = try await RecordedFront.home(dials: [.failure(.unreachable("Studio"))])
    var front = recorded.front
    front.arriving = { _ in folder }
    let visit = Visit(front: front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await untilObserved { visit.shown?.ended == true }
    visit.disconnect()
    await clock.passLastCopy(beside: 0)
    await cleared.until { !cleared.all.isEmpty }
    #expect(cleared.all == [false])
    #expect(visit.drainingVisits == 1)
    held.signal()
    await untilObserved { visit.drainingVisits == 0 }
  }

  @Test("two visits left clear their folders one at a time, so neither throws away what the other is pruning past")
  func foldersClearedInTurn() async throws {
    // Each clear says it began, then waits until the test lets clears return.
    let began = Told<Void>()
    let held = DispatchSemaphore(value: 0)
    let folder = ArrivalFolder(
      room: { .max },
      arrival: { nil },
      keep: { KeptItems(moved: $0) },
      reveal: { _ in },
      clear: {
        began.record(())
        held.wait()
      }
    )
    let unreachable = Result<Link, LinkError>.failure(.unreachable("Studio"))
    let recorded = try await RecordedFront.home(dials: [unreachable, unreachable])
    var front = recorded.front
    front.arriving = { _ in folder }
    let visit = Visit(front: front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    await untilObserved { visit.shown?.ended == true }
    visit.send(.again)
    await untilObserved { visit.shown?.ended == true }
    visit.disconnect()
    await clock.until(asleep: LastCopyRule.copy, LastCopyRule.copy)
    clock.advance(by: LastCopyRule.copy)
    await began.until { began.all.count == 1 }
    // Nothing says when a second clear would have begun beside the first, so the other visit's drain is given its
    // turns.
    await settle()
    #expect(began.all.count == 1)
    held.signal()
    held.signal()
    await untilObserved { visit.drainingVisits == 0 }
    #expect(began.all.count == 2)
  }
}
