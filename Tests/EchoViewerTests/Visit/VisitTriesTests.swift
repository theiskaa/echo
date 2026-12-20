import EchoLink
import EchoWire
import Testing

@testable import EchoViewer

struct VisitTriesTests {
  private static var shown: Watching {
    var watching = Watching(name: "Studio")
    watching.pictureShown = true
    return watching
  }

  private static var stopped: Watching {
    var watching = shown
    watching.ended = true
    return watching
  }

  private static var reopening: Watching {
    var watching = stopped
    watching.pictureProblem = .screenRecordingOff
    return watching
  }

  @Test("the first drop of a session that was in starts the count, and each end after it is one more try")
  func countsFromTheDrop() {
    var tries = VisitTries()
    let first = tries.ended(.closed, inFor: .seconds(30), givenUp: false, showing: Self.shown, at: .seconds(40))
    #expect(first.tries == 0 && first.since == .zero && first.wasIn)
    let second = tries.ended(.unreachable("a"), inFor: nil, givenUp: false, showing: Self.shown, at: .seconds(42))
    #expect(second.tries == 1 && second.since == .seconds(2))
    let third = tries.ended(.unreachable("a"), inFor: nil, givenUp: false, showing: Self.shown, at: .seconds(44))
    #expect(third.tries == 2 && third.since == .seconds(4))
  }

  @Test("a session that got in and dropped at once counts toward the drop before, and one that lasted starts afresh")
  func onlyALastingSessionStartsAfresh() {
    var tries = VisitTries()
    _ = tries.ended(.closed, inFor: .seconds(30), givenUp: false, showing: Self.shown, at: .seconds(40))
    let atOnce = tries.ended(.closed, inFor: .seconds(1), givenUp: false, showing: Self.shown, at: .seconds(50))
    #expect(atOnce.tries == 1 && atOnce.since == .seconds(10))
    let lasted = tries.ended(.closed, inFor: .seconds(2), givenUp: true, showing: Self.shown, at: .seconds(60))
    #expect(lasted.tries == 0 && lasted.since == .zero && lasted.givenUp)
  }

  @Test("a visit the Mac never let in has no drop to count from")
  func neverIn() {
    var tries = VisitTries()
    let end = tries.ended(.unreachable("a"), inFor: nil, givenUp: false, showing: nil, at: .seconds(5))
    #expect(!end.wasIn && !end.stopped && end.since == .zero)
  }

  @Test("after Screen Recording went off there one goodbye is the copy quitting, and a second is a Stop")
  func reopeningAllowsOneGoodbye() {
    var tries = VisitTries()
    let off = tries.ended(.closed, inFor: .seconds(30), givenUp: false, showing: Self.reopening, at: .seconds(40))
    #expect(off.stopped && off.reopening)
    let quitting = tries.ended(.closed, inFor: .zero, givenUp: false, showing: Self.stopped, at: .seconds(42))
    #expect(quitting.stopped && quitting.reopening)
    let turnedAway = tries.ended(.closed, inFor: .zero, givenUp: false, showing: Self.stopped, at: .seconds(44))
    #expect(turnedAway.stopped && !turnedAway.reopening)
  }

  @Test("a connection that lasts ends the reopening, so the goodbye after it is a Stop")
  func lastingEndsReopening() {
    var tries = VisitTries()
    _ = tries.ended(.closed, inFor: .seconds(30), givenUp: false, showing: Self.reopening, at: .seconds(40))
    let stopped = tries.ended(.closed, inFor: .seconds(20), givenUp: false, showing: Self.stopped, at: .seconds(70))
    #expect(stopped.stopped && !stopped.reopening)
  }

  @Test("a connection that lasts ends the reopening even before it draws, so the goodbye after it is a Stop")
  func lastingUndrawnEndsReopening() {
    var tries = VisitTries()
    _ = tries.ended(.closed, inFor: .seconds(30), givenUp: false, showing: Self.reopening, at: .seconds(40))
    var undrawn = Self.stopped
    undrawn.pictureShown = false
    let stopped = tries.ended(.closed, inFor: .seconds(20), givenUp: false, showing: undrawn, at: .seconds(70))
    #expect(stopped.stopped && !stopped.reopening)
  }

  @Test("a handover at once counts from the first, and the visit stops going on two minutes after it")
  func handoversAtOnce() {
    var tries = VisitTries()
    var goesOn = tries.handedOver(after: .zero, showing: Self.shown, at: .seconds(10), lasting: .seconds(120))
    #expect(goesOn)
    goesOn = tries.handedOver(after: .seconds(1), showing: Self.shown, at: .seconds(129), lasting: .seconds(120))
    #expect(goesOn)
    goesOn = tries.handedOver(after: .seconds(1), showing: Self.shown, at: .seconds(130), lasting: .seconds(120))
    #expect(!goesOn)
  }

  @Test("a handover from a session that lasted starts the two minutes afresh")
  func handoverAfterLasting() {
    var tries = VisitTries()
    _ = tries.handedOver(after: .zero, showing: Self.shown, at: .seconds(10), lasting: .seconds(120))
    var goesOn = tries.handedOver(after: .seconds(2), showing: Self.shown, at: .seconds(200), lasting: .seconds(120))
    #expect(goesOn)
    goesOn = tries.handedOver(after: .zero, showing: Self.shown, at: .seconds(300), lasting: .seconds(120))
    #expect(goesOn)
    let end = tries.ended(.closed, inFor: .zero, givenUp: false, showing: Self.shown, at: .seconds(310))
    #expect(end.since == .seconds(10) && end.tries == 0)
  }

  @Test("a session in a while that never drew its picture nor said why has none counts toward the drop before")
  func inWithoutAPicture() {
    var tries = VisitTries()
    _ = tries.ended(.closed, inFor: .seconds(30), givenUp: false, showing: Self.shown, at: .seconds(40))
    let unseen = Watching(name: "Studio")
    let blank = tries.ended(.closed, inFor: .seconds(5), givenUp: false, showing: unseen, at: .seconds(50))
    #expect(blank.tries == 1 && blank.since == .seconds(10))
    var locked = unseen
    locked.locked = true
    let waiting = tries.ended(.closed, inFor: .seconds(5), givenUp: false, showing: locked, at: .seconds(60))
    #expect(waiting.tries == 0 && waiting.since == .zero)
    let long = tries.ended(.closed, inFor: .seconds(30), givenUp: false, showing: unseen, at: .seconds(100))
    #expect(long.tries == 0 && long.since == .zero)
  }
}
