import CoreGraphics
import Testing

@testable import EchoMobile

struct ZoomTickTests {
  @Test("the 100% tick fires as a pinch passes it, again only after 2% away, and once as it meets an end")
  func tick() {
    var tick = ZoomTick()
    let ticks = [0.9, 1.01, 0.995, 1.005, 0.95, 1.1, 2, 2, 1.9].map {
      tick.shows($0, least: 0.25, most: 2)
    }
    #expect(ticks == [false, true, false, false, false, true, true, false, false])
  }
}
