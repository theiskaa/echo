import EchoTestSupport
import Network
import Testing

@testable import EchoLink

struct LinkListenerTests {
  @Test(
    "a connection that hasn't opened its three lanes in time is given up, and the lanes it did open are let go",
    .timeLimit(.minutes(1))
  )
  func laneLimit() async {
    let arrivals = LaneArrivals<String>()
    _ = await arrivals.add("control", as: .control)
    let asked = Recorder<Duration>()
    // The time is up as soon as it is asked for.
    await LinkListener.attend(arrivals, at: Doorway(now: { .zero }), from: "10.0.0.1", pause: asked.record) { _ in
      await arrivals.untilFinished()
      throw LinkError.closed
    }
    #expect(asked.all == [LinkParameters.laneLimit])
  }

  @Test(
    "a connection from an address with no place left is over at once, long before its time is up",
    .timeLimit(.minutes(1))
  )
  func noPlace() async {
    let doorway = Doorway(pace: DoorPace(room: 0), now: { .zero })
    await LinkListener.attend(LaneArrivals<String>(), at: doorway, from: "10.0.0.1", pause: ManualClock.never) { _ in
      try await ManualClock.never(.seconds(1))
    }
  }

  @Test("a connection that was let in costs its address nothing as it ends, and one never let in takes a place")
  func letInCostsNothing() async {
    let doorway = Doorway(pace: DoorPace(room: 1), now: { .zero })
    await LinkListener.attend(LaneArrivals<String>(), at: doorway, from: "10.0.0.1", pause: ManualClock.never) {
      cleared in
      cleared()
      throw LinkError.closed
    }
    await LinkListener.attend(LaneArrivals<String>(), at: doorway, from: "10.0.0.2", pause: ManualClock.never) { _ in
      throw LinkError.closed
    }
    let turned = Recorder<String>()
    _ = doorway.enter(from: "10.0.0.1") { turned.record("let in") }
    _ = doorway.enter(from: "10.0.0.2") { turned.record("never let in") }
    #expect(turned.all == ["never let in"])
  }

  @Test(
    "a connection whose session ended waits on its lanes, as Network goes on handing them, until the listener stops",
    .timeLimit(.minutes(1))
  )
  func listenerStops() async {
    let (started, start) = AsyncStream<Void>.makeStream()
    let doorway = Doorway(now: { .zero })
    let attending = Task {
      await LinkListener.attend(LaneArrivals<String>(), at: doorway, from: nil, pause: ManualClock.never) { cleared in
        cleared()
        start.yield()
        try await ManualClock.never(.seconds(1))
      }
    }
    var starting = started.makeAsyncIterator()
    await starting.next()
    attending.cancel()
    await attending.value
  }

  @Test(
    "a listener ends in closed once cancelled, whether Network's run then returns or throws",
    .timeLimit(.minutes(1))
  )
  func cancelled() async {
    for throwing in [false, true] {
      let listening = Task {
        try await LinkListener.listening {
          do {
            try await ManualClock.never(.seconds(1))
          } catch  where !throwing {}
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
      try await LinkListener.listening { throw LinkError.closed }
    }
    await #expect(throws: LinkError.cantListen) {
      try await LinkListener.listening {}
    }
  }
}
