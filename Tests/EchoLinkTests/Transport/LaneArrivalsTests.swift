import EchoWire
import Testing

@testable import EchoLink

struct LaneArrivalsTests {
  @Test("the three lanes are handed over as the last of them comes, in whatever order they came")
  func completes() async {
    let arrivals = LaneArrivals<String>()
    #expect(await arrivals.add("video", as: .video) == nil)
    #expect(await arrivals.add("control", as: .control) == nil)
    let lanes = await arrivals.add("input", as: .input)
    #expect(lanes?.control == "control")
    #expect(lanes?.input == "input")
    #expect(lanes?.video == "video")
  }

  @Test("a lane that comes twice makes no session, nor does one that comes after the connection was given up")
  func refuses() async {
    let arrivals = LaneArrivals<String>()
    _ = await arrivals.add("control", as: .control)
    _ = await arrivals.add("input", as: .input)
    #expect(await arrivals.add("input again", as: .input) == nil)
    await arrivals.finish()
    #expect(await arrivals.add("video", as: .video) == nil)
  }

  @Test("as its time is up a connection short of a lane is given up and its lanes let go, one with all three is not")
  func timeUp() async {
    let short = LaneArrivals<String>()
    _ = await short.add("control", as: .control)
    _ = await short.add("input", as: .input)
    #expect(await short.timeUp())
    await short.untilFinished()
    let whole = LaneArrivals<String>()
    for lane in Lane.session {
      _ = await whole.add("\(lane)", as: lane)
    }
    #expect(await !whole.timeUp())
    #expect(await whole.add("video again", as: .video) == nil)
  }
}
