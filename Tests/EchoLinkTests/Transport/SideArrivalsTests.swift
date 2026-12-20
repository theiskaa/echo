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
    await arrivals.arrived("before", reading: Self.none, as: Self.side)
    #expect(grants.load(ordering: .relaxed) == 0)
    var taken = arrivals.take()
      .makeAsyncIterator()
    #expect(grants.load(ordering: .relaxed) == 1)
    async let arriving: Void = arrivals.arrived("after", reading: Self.none, as: Self.side)
    await taken.next()?
      .end()
    await arriving
    #expect(grants.load(ordering: .relaxed) == 2)
  }

  @Test("a side stream no session takes is read to its end, what it carried dropped, before it is ended")
  func untakenRead() async {
    let arrivals = SideArrivals(keptBy: Self.keeping) { _ in }
    let read = Recorder<String>()
    await arrivals.arrived("untaken", reading: Self.recording(read), as: Self.side)
    #expect(read.all == ["unread untaken"])
  }

  @Test(
    "a side stream that arrives as it fills this Mac is read and ended, never handed to the session",
    .timeLimit(.minutes(1))
  )
  func noneHandedAsItFills() async {
    // Room for less than the stream's own weight, so keeping it fills this Mac.
    let kept = KeptParts(most: EndedConnections.unread - 1, forGood: true)
    let arrivals = SideArrivals(keptBy: kept) { _ in }
    let streams = arrivals.take()
    let read = Recorder<String>()
    await arrivals.arrived("filling", reading: Self.recording(read), as: Self.side)
    #expect(kept.filled.hasEnded)
    #expect(read.all == ["unread filling"])
    arrivals.close()
    var handed = 0
    for await _ in streams {
      handed += 1
    }
    #expect(handed == 0)
  }

  @Test(
    "a side stream the session takes is left for it to read, and what it left unread read once it ends it",
    .timeLimit(.minutes(1))
  )
  func takenLeft() async {
    let arrivals = SideArrivals(keptBy: Self.keeping) { _ in }
    let read = Recorder<String>()
    var taken = arrivals.take()
      .makeAsyncIterator()
    async let arriving: Void = arrivals.arrived("taken", reading: Self.recording(read), as: Self.side)
    await taken.next()?
      .end()
    await arriving
    #expect(read.all == ["leftover taken"])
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
    let closing = DispatchSemaphore(value: 0)
    let closed = DispatchSemaphore(value: 0)
    let granted = DispatchSemaphore(value: 0)
    let order = Recorder<String>()
    let arrivals = SideArrivals(keptBy: Self.keeping) { _ in
      inGrant.signal()
      _ = release.wait(timeout: .now() + Self.bound)
      order.record("granted")
      granted.signal()
    }
    let streams = arrivals.take()
    Thread { arrivals.ended() }
      .start()
    #expect(inGrant.wait(timeout: .now() + Self.bound) == .success)
    Thread {
      closing.signal()
      arrivals.close()
      order.record("closed")
      closed.signal()
    }
    .start()
    #expect(closing.wait(timeout: .now() + Self.bound) == .success)
    // The moment a close that had begun needs to return, were it not to wait for the grant under way. Waiting longer
    // only gives a broken close more time to show itself; a close that waits never passes before the grant.
    let returnedFirst = closed.wait(timeout: .now() + .milliseconds(100)) == .success
    release.signal()
    #expect(returnedFirst || closed.wait(timeout: .now() + Self.bound) == .success)
    #expect(granted.wait(timeout: .now() + Self.bound) == .success)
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
  // How long a thread that should go on at once is waited for before the test says it never did.
  private static let bound = DispatchTimeInterval.seconds(10)

  private static let none = SideReading<String>(unread: { _ in }, leftover: { _ in })

  private static func recording(_ read: Recorder<String>) -> SideReading<String> {
    SideReading(unread: { read.record("unread \($0)") }, leftover: { read.record("leftover \($0)") })
  }

  private static func side(_ hold: SideHold<String>) -> SideStream<FileMessage> {
    SideStream(
      send: { _ in },
      receive: { _ in nil },
      finish: {},
      end: { hold.release() }
    )
  }
}
