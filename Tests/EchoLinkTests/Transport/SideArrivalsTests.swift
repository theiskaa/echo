import Dispatch
import EchoWire
import Synchronization
import Testing

@testable import EchoLink

struct SideArrivalsTests {
  @Test("a Mac that was never let in is granted no stream more, however many of its streams end")
  func neverLetIn() {
    let grants = Atomic(0)
    let arrivals = SideArrivals { grants.add($0, ordering: .relaxed) }
    for _ in 0..<LinkParameters.streams * 2 {
      arrivals.ended()
    }
    #expect(grants.load(ordering: .relaxed) == 0)
  }

  @Test("what ended before the session took the streams is granted as it takes them, and each one after as it ends")
  func owed() {
    let grants = Atomic(0)
    let arrivals = SideArrivals { grants.add($0, ordering: .relaxed) }
    arrivals.ended()
    arrivals.ended()
    let streams = arrivals.take()
    #expect(grants.load(ordering: .relaxed) == 2)
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 3)
    arrivals.close()
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 4)
    withExtendedLifetime(streams) {}
  }

  @Test(
    "a side stream that arrives and ends on a connection never let in grants nothing, and is granted once one is",
    .timeLimit(.minutes(1))
  )
  func arrivedNeverLetIn() async {
    let grants = Atomic(0)
    let arrivals = SideArrivals { grants.add($0, ordering: .relaxed) }
    await arrivals.arrived("before", as: Self.side)
    #expect(grants.load(ordering: .relaxed) == 0)
    var taken = arrivals.take()
      .makeAsyncIterator()
    #expect(grants.load(ordering: .relaxed) == 1)
    async let arriving: Void = arrivals.arrived("after", as: Self.side)
    await taken.next()?
      .end()
    await arriving
    #expect(grants.load(ordering: .relaxed) == 2)
  }

  @Test("grants on one connection take turns, so none is lost as its streams end side by side")
  func grantsInTurn() {
    // Raised as Network's allowance is: a read, then a write.
    let allowance = Atomic(0)
    let arrivals = SideArrivals { more in
      let read = allowance.load(ordering: .relaxed)
      for _ in 0..<100 {
        _ = allowance.load(ordering: .relaxed)
      }
      allowance.store(read + more, ordering: .relaxed)
    }
    let streams = arrivals.take()
    DispatchQueue.concurrentPerform(iterations: 10_000) { _ in
      arrivals.ended()
    }
    #expect(allowance.load(ordering: .relaxed) == 10_000)
    withExtendedLifetime(streams) {}
  }

  @Test("a grant waiting on Network never holds up a stream being handed to the session")
  func grantApart() {
    let entered = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    let waitedOut = Atomic(false)
    let arrivals = SideArrivals { _ in
      entered.signal()
      if release.wait(timeout: .now() + .seconds(5)) == .timedOut {
        waitedOut.store(true, ordering: .relaxed)
      }
    }
    let streams = arrivals.take()
    DispatchQueue.global()
      .async { arrivals.ended() }
    entered.wait()
    #expect(arrivals.offer(Self.side(SideHold("stream") { _ in })))
    release.signal()
    let held = waitedOut.load(ordering: .relaxed)
    #expect(!held)
    withExtendedLifetime(streams) {}
  }

  // A side stream whose end only settles its hold.
  private static func side(_ hold: SideHold<String>) -> SideStream<FileMessage> {
    SideStream(
      send: { _ in },
      receive: { _ in nil },
      finish: {},
      end: { hold.release() }
    )
  }
}
