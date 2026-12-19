import Synchronization
import Testing

@testable import EchoLink

struct RaceTests {
  @Test("the first outcome wins, later ones are ignored, and the losers are stopped once")
  func race() async {
    let race = Race<Int>()
    let stops = Mutex(0)
    race.onSettle { stops.withLock { $0 += 1 } }
    race.settle(1)
    race.settle(2)
    race.onSettle { stops.withLock { $0 += 1 } }
    let first = await withCheckedContinuation { race.wait($0) }
    #expect(first == 1)
    #expect(stops.withLock { $0 } == 2)
  }

  // An outcome that says nothing but whether it is still held.
  private final class Outcome: Sendable {}

  @Test("an outcome is kept for a waiter still to come, and once handed over the race, still held, holds it no more")
  func handedOver() async {
    weak var early: Outcome?
    weak var waited: Outcome?
    let race = Race<Outcome>()
    let late = Race<Outcome>()
    do {
      let made = Outcome()
      early = made
      late.settle(made)
    }
    #expect(early != nil)
    do {
      let first = await withCheckedContinuation { waiting in
        race.wait(waiting)
        race.settle(Outcome())
      }
      waited = first
      let kept = await withCheckedContinuation { late.wait($0) }
      #expect(kept === early)
    }
    #expect(waited == nil)
    #expect(early == nil)
    #expect(race.settle(Outcome()) == false)
    #expect(late.settle(Outcome()) == false)
  }
}
