import Dispatch
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoLink

struct SideArrivalsTests {
  // As below macOS 27.
  private static let keeping = KeptParts(most: .max, forGood: true)

  @Test("where nothing is kept, this Mac grants no stream, as Network grants one as each is let go")
  func lettingGo() {
    let grants = Atomic(0)
    let arrivals = SideArrivals(keptBy: KeptParts(most: .max, forGood: false)) { grants.add($0, ordering: .relaxed) }
    arrivals.ended()
    let streams = arrivals.take()
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 0)
    withExtendedLifetime(streams) {}
  }

  @Test("a Mac that was never let in is granted no stream more, however many of its streams end")
  func neverLetIn() {
    let grants = Atomic(0)
    let arrivals = SideArrivals(keptBy: Self.keeping) { grants.add($0, ordering: .relaxed) }
    for _ in 0..<LinkParameters.streams * 2 {
      arrivals.ended()
    }
    #expect(grants.load(ordering: .relaxed) == 0)
  }

  @Test("what ended before the session took them is granted as it does, then one as each ends, none once it is over")
  func owed() {
    let grants = Atomic(0)
    let arrivals = SideArrivals(keptBy: Self.keeping) { grants.add($0, ordering: .relaxed) }
    arrivals.ended()
    arrivals.ended()
    let streams = arrivals.take()
    #expect(grants.load(ordering: .relaxed) == 2)
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 3)
    arrivals.close()
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 3)
    withExtendedLifetime(streams) {}
  }

  @Test("a Mac never let in is granted no stream more once its session is over, however many of its streams end")
  func neverLetInAfterSession() {
    let grants = Atomic(0)
    let arrivals = SideArrivals(keptBy: Self.keeping) { grants.add($0, ordering: .relaxed) }
    arrivals.ended()
    arrivals.close()
    for _ in 0..<LinkParameters.streams * 2 {
      arrivals.ended()
    }
    #expect(grants.load(ordering: .relaxed) == 0)
  }

  @Test(
    "a side stream that arrives and ends on a connection never let in grants nothing, and is granted once one is",
    .timeLimit(.minutes(1))
  )
  func arrivedNeverLetIn() async {
    let grants = Atomic(0)
    let arrivals = SideArrivals(keptBy: Self.keeping) { grants.add($0, ordering: .relaxed) }
    await arrivals.arrived("before", unread: Self.none, as: Self.side)
    #expect(grants.load(ordering: .relaxed) == 0)
    var taken = arrivals.take()
      .makeAsyncIterator()
    #expect(grants.load(ordering: .relaxed) == 1)
    async let arriving: Void = arrivals.arrived("after", unread: Self.none, as: Self.side)
    await taken.next()?
      .end()
    await arriving
    #expect(grants.load(ordering: .relaxed) == 2)
  }

  @Test("a side stream no session takes is read to its end, what it carried dropped, before it is ended")
  func untakenRead() async {
    let arrivals = SideArrivals(keptBy: Self.keeping) { _ in }
    let read = Recorder<String>()
    await arrivals.arrived("untaken", unread: { read.record($0) }, as: Self.side)
    #expect(read.all == ["untaken"])
  }

  @Test("a side stream the session takes is left for it to read", .timeLimit(.minutes(1)))
  func takenLeft() async {
    let arrivals = SideArrivals(keptBy: Self.keeping) { _ in }
    let read = Recorder<String>()
    var taken = arrivals.take()
      .makeAsyncIterator()
    async let arriving: Void = arrivals.arrived("taken", unread: { read.record($0) }, as: Self.side)
    await taken.next()?
      .end()
    await arriving
    #expect(read.all.isEmpty)
  }

  @Test("streams count as taken once a session takes them, and stay so once it is over")
  func takenOnce() {
    let arrivals = SideArrivals(keptBy: Self.keeping) { _ in }
    #expect(!arrivals.taken)
    let streams = arrivals.take()
    #expect(arrivals.taken)
    arrivals.close()
    #expect(arrivals.taken)
    withExtendedLifetime(streams) {}
  }

  @Test("once this Mac keeps too much no stream more is granted, owed or not")
  func noGrantOnceFull() {
    let kept = KeptParts(most: 0, forGood: true)
    let grants = Atomic(0)
    let arrivals = SideArrivals(keptBy: kept) { grants.add($0, ordering: .relaxed) }
    arrivals.ended()
    kept.keep(0, weighing: 1)
    let streams = arrivals.take()
    arrivals.ended()
    #expect(grants.load(ordering: .relaxed) == 0)
    withExtendedLifetime(streams) {}
  }

  @Test("a grant under way is made before the session's close returns, and none after it")
  func closeWaitsForGrant() {
    let inGrant = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    let closed = DispatchSemaphore(value: 0)
    let granted = DispatchSemaphore(value: 0)
    let order = Recorder<String>()
    let arrivals = SideArrivals(keptBy: Self.keeping) { _ in
      inGrant.signal()
      release.wait()
      order.record("granted")
      granted.signal()
    }
    let streams = arrivals.take()
    Thread { arrivals.ended() }
      .start()
    inGrant.wait()
    Thread {
      arrivals.close()
      order.record("closed")
      closed.signal()
    }
    .start()
    // The moment a close needs to return, were it not to wait for the grant under way.
    let returnedFirst = closed.wait(timeout: .now() + .milliseconds(100)) == .success
    release.signal()
    if !returnedFirst {
      closed.wait()
    }
    granted.wait()
    #expect(order.all == ["granted", "closed"])
    arrivals.ended()
    #expect(order.all == ["granted", "closed"])
    withExtendedLifetime(streams) {}
  }

  @Test("grants on one connection take turns, so none is lost as its streams end side by side")
  func grantsInTurn() {
    // Raised as Network's allowance is: a read, then a write.
    let allowance = Atomic(0)
    let arrivals = SideArrivals(keptBy: Self.keeping) { more in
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

  @Test("a grant asks Network outside the lock that hands streams to the session, so one can be handed over meanwhile")
  func grantApart() {
    let arrivals = Mutex<SideArrivals?>(nil)
    let handed = Atomic(false)
    let made = SideArrivals(keptBy: Self.keeping) { _ in
      // Taking the same lock again on this thread stops the process, so this fails loudly if the grant holds it.
      let offered = arrivals.withLock { $0 }?
        .offer(Self.side(SideHold("stream") { _ in }))
      handed.store(offered == true, ordering: .relaxed)
    }
    arrivals.withLock { $0 = made }
    let streams = made.take()
    made.ended()
    let wasHanded = handed.load(ordering: .relaxed)
    #expect(wasHanded)
    withExtendedLifetime(streams) {}
  }

  // A side stream whose end only settles its hold.
  private static func none(_ stream: String) async {}

  private static func side(_ hold: SideHold<String>) -> SideStream<FileMessage> {
    SideStream(
      send: { _ in },
      receive: { _ in nil },
      finish: {},
      end: { hold.release() }
    )
  }
}
