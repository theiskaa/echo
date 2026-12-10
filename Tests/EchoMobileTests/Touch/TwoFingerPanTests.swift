import CoreGraphics
import Testing

@testable import EchoMobile

struct TwoFingerPanTests {
  private let along = CGPoint(x: 0, y: -20)

  @Test("two fingers that move before they spread scroll the Mac, the first step all they moved")
  func scrolls() {
    var pan = TwoFingerPan()
    #expect(pan.began(rightEdge: false).isEmpty)
    #expect(pan.moved(by: CGPoint(x: 0, y: -4)).isEmpty)
    #expect(pan.moved(by: CGPoint(x: 0, y: -8)) == [.scroll(CGPoint(x: 0, y: -12), .began)])
    #expect(pan.moved(by: along) == [.scroll(along, .changed)])
    #expect(pan.lifted(cancelled: false) == [.scroll(.zero, .ended)])
  }

  @Test("a third finger ends the scroll, and the next two-finger scroll works")
  func thirdFinger() {
    var pan = TwoFingerPan()
    _ = pan.began(rightEdge: false)
    _ = pan.moved(by: along)
    #expect(pan.thirdFinger() == [.scroll(.zero, .ended)])
    #expect(pan.moved(by: along).isEmpty)
    #expect(pan.lifted(cancelled: false).isEmpty)
    _ = pan.began(rightEdge: false)
    #expect(pan.moved(by: along) == [.scroll(along, .began)])
  }

  @Test("two fingers landing at the right edge swipe for Notification Center")
  func notificationCenter() {
    var pan = TwoFingerPan()
    #expect(pan.began(rightEdge: true) == [.swipeBegan])
    #expect(pan.moved(by: CGPoint(x: -30, y: 0)) == [.swipeMoved(CGPoint(x: -30, y: 0))])
    #expect(pan.lifted(cancelled: false) == [.swipeEnded])
  }

  @Test("two fingers swiping in from the right edge never pinch, however they spread")
  func edgeNeverPinches() {
    var pan = TwoFingerPan()
    _ = pan.began(rightEdge: true)
    let pinches = pan.pinched(1.5)
    #expect(!pinches)
  }

  @Test("two fingers that spread first pinch, and scroll nothing however far they then move")
  func pinches() {
    var pan = TwoFingerPan()
    let pinches = pan.pinched(1.5)
    #expect(pinches)
    _ = pan.began(rightEdge: true)
    #expect(pan.moved(by: CGPoint(x: -80, y: 0)).isEmpty)
    #expect(pan.lifted(cancelled: true).isEmpty)
  }
}
