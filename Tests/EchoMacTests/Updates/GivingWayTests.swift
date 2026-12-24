import Testing

@testable import EchoMac

struct GivingWayTests {
  @Test("a launch gives way in turn to each copy that started before it, as the one it waited for may have ended")
  func eachInTurn() {
    var way = GivingWay()
    #expect(way.look(1) { true } == .wait)
    #expect(way.look(2) { true } == .wait)
    #expect(way.look(2) { true } == .quit)
  }

  @Test("once the copy it gave way to has gone, a launch quits beside the one an update left there, and starts alone")
  func onceItHasGone() {
    for (besideAnother, step) in [(true, GivingWay.Step.quit), (false, .start)] {
      var way = GivingWay()
      #expect(way.look(1) { true } == .wait)
      #expect(way.look(nil) { besideAnother } == step)
    }
  }

  @Test("a launch that found no copy before it starts, whichever opened after it")
  func firstOfAll() {
    var way = GivingWay()
    #expect(way.look(nil) { true } == .start)
  }
}
