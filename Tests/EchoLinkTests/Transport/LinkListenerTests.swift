import EchoTestSupport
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
    await LinkListener.attend(arrivals, turnedAway: Ending(), pause: asked.record) {
      await arrivals.untilFinished()
      throw LinkError.closed
    }
    #expect(asked.all == [LinkParameters.laneLimit])
  }

  @Test("a connection turned away at the door is over at once, long before its time is up", .timeLimit(.minutes(1)))
  func turnedAway() async {
    let arrivals = LaneArrivals<String>()
    let turnedAway = Ending()
    turnedAway.finish()
    await LinkListener.attend(arrivals, turnedAway: turnedAway, pause: ManualClock.never) {
      await arrivals.untilFinished()
      throw LinkError.closed
    }
  }

  @Test("a connection whose session ended is over as its lanes end, not when its time is up", .timeLimit(.minutes(1)))
  func sessionEnded() async {
    await LinkListener.attend(LaneArrivals<String>(), turnedAway: Ending(), pause: ManualClock.never) {
      throw LinkError.closed
    }
  }
}
