import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct TrackpadScrollTests {
  @Test("a scroll is a swipe only with the chosen key held on the keyboard and no other modifier down anywhere")
  func began() {
    let cases: [(keyboard: Modifiers, down: Modifiers, key: SwipeKey, kind: TrackpadScroll.Kind)] = [
      (.control, [], .control, .swipe),
      ([.control, .capsLock], .control, .control, .swipe),
      ([.control, .shift], [], .control, .scroll),
      (.control, .shift, .control, .scroll),
      ([], .control, .control, .scroll),
      (.option, [], .control, .scroll),
      (.option, [], .option, .swipe),
      (.control, [], .off, .scroll),
    ]
    for (keyboard, down, key, kind) in cases {
      var scroll = TrackpadScroll()
      #expect(scroll.began(onPicture: true, keyboard: keyboard, down: down, key: key) == kind)
      #expect(scroll.kind == kind)
    }
  }

  @Test("a scroll begun off the picture is nothing, the key held or not")
  func offPicture() {
    var scroll = TrackpadScroll()
    #expect(scroll.began(onPicture: false, keyboard: .control, down: [], key: .control) == .nothing)
    #expect(scroll.began(onPicture: false, keyboard: [], down: [], key: .control) == .nothing)
  }

  @Test("a swipe's travel adds up from its start, and the next scroll starts from nothing")
  func travel() {
    var scroll = TrackpadScroll()
    _ = scroll.began(onPicture: true, keyboard: .control, down: [], key: .control)
    _ = scroll.moved(by: CGPoint(x: 2, y: -30))
    #expect(scroll.moved(by: CGPoint(x: 1, y: -40)) == CGPoint(x: 3, y: -70))
    _ = scroll.began(onPicture: true, keyboard: .control, down: [], key: .control)
    #expect(scroll.moved(by: CGPoint(x: 0, y: 5)) == CGPoint(x: 0, y: 5))
  }
}
