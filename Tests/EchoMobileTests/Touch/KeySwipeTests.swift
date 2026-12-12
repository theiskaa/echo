import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct KeySwipeTests {
  @Test("a scroll is a swipe only with the chosen key held and no other modifier, Caps Lock aside, and never with Off")
  func began() {
    let cases: [(held: Modifiers, key: SwipeKey, swipes: Bool)] = [
      (.control, .control, true),
      ([.control, .capsLock], .control, true),
      ([.control, .shift], .control, false),
      (.option, .control, false),
      ([], .control, false),
      (.option, .option, true),
      (.control, .off, false),
    ]
    for (held, key, swipes) in cases {
      var swipe = KeySwipe()
      #expect(swipe.began(holding: held, key: key) == swipes)
      #expect(swipe.isSwiping == swipes)
    }
  }

  @Test("a swipe's travel adds up from its start, and the next scroll starts from nothing")
  func travel() {
    var swipe = KeySwipe()
    _ = swipe.began(holding: .control, key: .control)
    _ = swipe.moved(by: CGPoint(x: 2, y: -30))
    #expect(swipe.moved(by: CGPoint(x: 1, y: -40)) == CGPoint(x: 3, y: -70))
    _ = swipe.began(holding: .control, key: .control)
    #expect(swipe.moved(by: CGPoint(x: 0, y: 5)) == CGPoint(x: 0, y: 5))
  }
}
