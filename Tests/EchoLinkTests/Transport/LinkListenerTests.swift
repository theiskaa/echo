import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoLink

struct LinkListenerTests {
  private static let stranger = KeyHash.sample("stranger")
  // Where stopping is not what is tested.
  private static let goesOnTaking: @Sendable () -> Void = {}

  @Test(
    "a connection that hasn't opened its three lanes in time is given up, and the lanes it did open are let go",
    .timeLimit(.minutes(1))
  )
  func laneLimit() async {
    let arrivals = LaneArrivals<String>()
    _ = await arrivals.add("control", as: .control)
    let asked = Recorder<Duration>()
    let visit = DoorVisit(at: Doorway(now: { .zero }), from: "10.0.0.1") { _ in false }
    // The time is up as soon as it is asked for.
    await LinkListener.attend(arrivals, visit: visit, over: Ending(), ending: Ending(), pause: asked.record) {
      await arrivals.untilFinished()
      throw LinkError.closed
    }
    #expect(asked.all == [LinkParameters.laneLimit])
  }

  @Test(
    "a connection turned away as its key shows is over at once, long before its time is up",
    .timeLimit(.minutes(1))
  )
  func turnedAway() async {
    let visit = DoorVisit(at: Doorway(pace: DoorPace(room: 0), now: { .zero }), from: "10.0.0.1") { _ in false }
    await LinkListener.attend(
      LaneArrivals<String>(),
      visit: visit,
      over: Ending(),
      ending: Ending(),
      pause: ManualClock.never
    ) {
      _ = await visit.through(Self.stranger)
      try await ManualClock.never(.seconds(1))
    }
  }

  @Test("a connection that was let in costs its address nothing as it ends, and one never let in takes a place")
  func letInCostsNothing() async {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    let letIn = DoorVisit(at: doorway, from: "10.0.0.1") { _ in false }
    await LinkListener.attend(
      LaneArrivals<String>(),
      visit: letIn,
      over: Ending(),
      ending: Ending(),
      pause: ManualClock.never
    ) {
      _ = await letIn.through(Self.stranger)
      letIn.letIn()
      throw LinkError.closed
    }
    let never = DoorVisit(at: doorway, from: "10.0.0.2") { _ in false }
    await LinkListener.attend(
      LaneArrivals<String>(),
      visit: never,
      over: Ending(),
      ending: Ending(),
      pause: ManualClock.never
    ) {
      _ = await never.through(Self.stranger)
      throw LinkError.closed
    }
    #expect(!doorway.refuses("10.0.0.1"))
    #expect(doorway.refuses("10.0.0.2"))
  }

  @Test(
    "a connection whose session is over is let go, though Network goes on handing it streams",
    .timeLimit(.minutes(1))
  )
  func sessionOver() async {
    let arrivals = LaneArrivals<String>()
    for lane in Lane.session {
      _ = await arrivals.add("\(lane)", as: lane)
    }
    let over = Ending()
    let visit = DoorVisit(at: Doorway(now: { .zero }), from: nil) { _ in true }
    let attending = Task {
      await LinkListener.attend(arrivals, visit: visit, over: over, ending: Ending(), pause: ManualClock.never) {
        try await ManualClock.never(.seconds(1))
      }
    }
    over.finish()
    await attending.value
    #expect(await arrivals.add("late", as: .control) == .refused)
  }

  @Test("a connection that ends before its three lanes came is let go at once", .timeLimit(.minutes(1)))
  func endedEarly() async {
    let arrivals = LaneArrivals<String>()
    _ = await arrivals.add("control", as: .control)
    let ending = Ending()
    let visit = DoorVisit(at: Doorway(now: { .zero }), from: nil) { _ in true }
    let attending = Task {
      await LinkListener.attend(arrivals, visit: visit, over: Ending(), ending: ending, pause: ManualClock.never) {
        try await ManualClock.never(.seconds(1))
      }
    }
    ending.finish()
    await attending.value
  }

  @Test(
    "a connection that ends with its three lanes here is let go only once its session is over",
    .timeLimit(.minutes(1))
  )
  func endedInSession() async {
    let arrivals = LaneArrivals<String>()
    for lane in Lane.session {
      _ = await arrivals.add("\(lane)", as: lane)
    }
    let (over, ending, returned) = (Ending(), Ending(), Ending())
    let visit = DoorVisit(at: Doorway(now: { .zero }), from: nil) { _ in true }
    let attending = Task {
      defer { returned.finish() }
      await LinkListener.attend(arrivals, visit: visit, over: over, ending: ending, pause: ManualClock.never) {
        try await ManualClock.never(.seconds(1))
      }
    }
    ending.finish()
    await settle()
    #expect(!returned.hasEnded)
    over.finish()
    await attending.value
  }

  @Test(
    "a connection whose session runs waits on it until the listener stops",
    .timeLimit(.minutes(1))
  )
  func listenerStops() async {
    let (started, start) = AsyncStream<Void>.makeStream()
    let visit = DoorVisit(at: Doorway(now: { .zero }), from: nil) { _ in true }
    let returned = Recorder<Bool>()
    let attending = Task {
      await LinkListener.attend(
        LaneArrivals<String>(),
        visit: visit,
        over: Ending(),
        ending: Ending(),
        pause: ManualClock.never
      ) {
        start.yield()
        try await ManualClock.never(.seconds(1))
      }
      returned.record(true)
    }
    var starting = started.makeAsyncIterator()
    await starting.next()
    await settle()
    #expect(returned.all.isEmpty)
    attending.cancel()
    await attending.value
    #expect(returned.all == [true])
  }

  @Test(
    "a listener ends in closed once cancelled, whether Network's run then returns or throws",
    .timeLimit(.minutes(1))
  )
  func cancelled() async {
    for throwing in [false, true] {
      let listening = Task {
        try await LinkListener.listening(
          until: Ending(),
          sessions: RunningSessions(full: Ending()),
          stopTaking: Self.goesOnTaking
        ) {
          do {
            try await ManualClock.never(.seconds(1))
          } catch {
            if throwing {
              throw error
            }
          }
        }
      }
      listening.cancel()
      await #expect(throws: LinkError.closed) {
        try await listening.value
      }
    }
  }

  @Test("a listener that can't listen, or stops by itself, says it can't listen")
  func cantListen() async {
    await #expect(throws: LinkError.cantListen) {
      try await LinkListener.listening(
        until: Ending(),
        sessions: RunningSessions(full: Ending()),
        stopTaking: Self.goesOnTaking
      ) {
        throw LinkError.closed
      }
    }
    await #expect(throws: LinkError.cantListen) {
      try await LinkListener.listening(
        until: Ending(),
        sessions: RunningSessions(full: Ending()),
        stopTaking: Self.goesOnTaking
      ) {}
    }
  }

  @Test("a listener stops, saying it is too full, once the shared Mac keeps too much", .timeLimit(.minutes(1)))
  func overfull() async {
    let full = Ending()
    let listening = Task {
      try await LinkListener.listening(
        until: full,
        sessions: RunningSessions(full: full),
        stopTaking: Self.goesOnTaking
      ) {
        try await ManualClock.never(.seconds(1))
      }
    }
    full.finish()
    await #expect(throws: LinkError.overfull) {
      try await listening.value
    }
  }

  @Test(
    "a listener too full takes no new connection and starts no new session, and stops once the running one is over",
    .timeLimit(.minutes(1))
  )
  func overfullLetsSessionFinish() async {
    let full = Ending()
    let sessions = RunningSessions(full: full)
    let stopped = Ending()
    let ended = Ending()
    #expect(await sessions.start())
    let listening = Task {
      defer { ended.finish() }
      try await LinkListener.listening(until: full, sessions: sessions, stopTaking: { stopped.finish() }) {
        try await ManualClock.never(.seconds(1))
      }
    }
    full.finish()
    await stopped.wait()
    #expect(!(await sessions.start()))
    await settle()
    #expect(!ended.hasEnded)
    await sessions.end()
    await #expect(throws: LinkError.overfull) {
      try await listening.value
    }
  }

  @Test("no session starts once this Mac keeps too much, though the listener hasn't closed its sessions yet")
  func noSessionOnceFull() async {
    let full = Ending()
    let sessions = RunningSessions(full: full)
    full.finish()
    #expect(!(await sessions.start()))
  }

  @Test("a listener cancelled before it starts ends in closed, even with this Mac too full or its port taken")
  func cancelledFirst() async {
    let kept = KeptParts(most: 0, forGood: true)
    kept.keep(0, weighing: 1)
    let listener = LinkListener(
      identity: Identity.sample("host"),
      advert: nil,
      port: 0,
      paired: { _ in false },
      pace: DoorPace(),
      kept: kept,
      clock: ManualClock()
    )
    let running = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      try await listener.run { _ in }
    }
    await #expect(throws: LinkError.closed) {
      try await running.value
    }
  }
}
