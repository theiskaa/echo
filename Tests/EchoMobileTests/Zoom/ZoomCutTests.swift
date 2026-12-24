import CoreGraphics
import Testing

@testable import EchoMobile

struct ZoomCutTests {
  @Test("a room that changes again as the cut is on its way is gone to from there, at the speed the cut has")
  func sentOn() {
    let small = CGRect(x: 0, y: 0, width: 402, height: 260)
    let tall = CGRect(x: 0, y: 0, width: 402, height: 460)
    var cut = ZoomCut(from: 460, speed: .zero, to: small, response: 0.4)
    cut.step(at: 1.05, after: 1)
    var onward = ZoomCut(from: cut.frame.maxY, speed: cut.speed, to: tall, response: 0.4)
    #expect(onward.frame.maxY == cut.frame.maxY)
    onward.step(at: 1.051, after: 1.05)
    cut.step(at: 1.051, after: 1.05)
    #expect(abs(onward.frame.maxY - cut.frame.maxY) < 0.1)
    #expect(!onward.rests)
    onward.step(at: 3, after: 1.051)
    #expect(onward.rests)
  }
}
