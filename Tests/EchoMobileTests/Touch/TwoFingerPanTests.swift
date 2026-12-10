import CoreGraphics
import Testing

@testable import EchoMobile

struct TwoFingerPanTests {
  private let along = CGPoint(x: 0, y: -20)

  @Test("two fingers that move before they spread scroll the Mac, the first step all they moved")
  func scrolls() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: false)
    #expect(pan.moved(by: CGPoint(x: 0, y: -4), acts: true).isEmpty)
    #expect(pan.moved(by: CGPoint(x: 0, y: -8), acts: true) == [.scroll(CGPoint(x: 0, y: -12), .began)])
    #expect(pan.moved(by: along, acts: true) == [.scroll(along, .changed)])
    #expect(pan.lifted(cancelled: false, acts: true) == [.scroll(.zero, .ended)])
  }

  @Test("until the count of fingers has settled nothing begins, and what they moved meanwhile goes with the first step")
  func waitsForTheCount() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: false)
    #expect(pan.moved(by: along, acts: false).isEmpty)
    #expect(pan.moved(by: along, acts: false).isEmpty)
    #expect(pan.moved(by: along, acts: true) == [.scroll(CGPoint(x: 0, y: -60), .began)])
  }

  @Test("two fingers that flick and lift before the count settled scroll all they moved as they lift, unless cancelled")
  func quickFlick() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: false)
    _ = pan.moved(by: along, acts: false)
    #expect(pan.lifted(cancelled: false, acts: true) == [.scroll(along, .began), .scroll(.zero, .ended)])
    pan.began(rightEdge: false)
    _ = pan.moved(by: along, acts: false)
    #expect(pan.lifted(cancelled: true, acts: true).isEmpty)
  }

  @Test("a third finger ends the scroll, and the next two-finger scroll works")
  func thirdFinger() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: false)
    _ = pan.moved(by: along, acts: true)
    #expect(pan.thirdFinger() == [.scroll(.zero, .ended)])
    #expect(pan.moved(by: along, acts: true).isEmpty)
    #expect(pan.lifted(cancelled: false, acts: true).isEmpty)
    pan.began(rightEdge: false)
    #expect(pan.moved(by: along, acts: true) == [.scroll(along, .began)])
  }

  @Test("a third finger landing before the two began anything leaves nothing of theirs to go, also as they lift")
  func thirdFingerFirst() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: false)
    _ = pan.moved(by: along, acts: false)
    #expect(pan.thirdFinger().isEmpty)
    #expect(pan.moved(by: along, acts: true).isEmpty)
    #expect(pan.lifted(cancelled: false, acts: true).isEmpty)
  }

  @Test("two fingers landing at the right edge swipe for Notification Center, from where they began to move")
  func notificationCenter() {
    var pan = TwoFingerPan()
    let left = CGPoint(x: -30, y: 0)
    pan.began(rightEdge: true)
    #expect(pan.moved(by: left, acts: false).isEmpty)
    #expect(pan.moved(by: left, acts: true) == [.swipeBegan, .swipeMoved(CGPoint(x: -60, y: 0))])
    #expect(pan.moved(by: left, acts: true) == [.swipeMoved(CGPoint(x: -90, y: 0))])
    #expect(pan.lifted(cancelled: false, acts: true) == [.swipeEnded])
  }

  @Test("two fingers swiping in from the right edge never pinch, however they spread")
  func edgeNeverPinches() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: true)
    let pinches = pan.pinched(1.5)
    #expect(!pinches)
  }

  @Test("two fingers that spread first pinch, and scroll nothing however far they then move")
  func pinches() {
    var pan = TwoFingerPan()
    let pinches = pan.pinched(1.5)
    #expect(pinches)
    pan.began(rightEdge: true)
    #expect(pan.moved(by: CGPoint(x: -80, y: 0), acts: true).isEmpty)
    #expect(pan.lifted(cancelled: true, acts: true).isEmpty)
  }

  @Test("two fingers that move together scroll, and neither a drift apart nor a later spread switches the scale")
  func travelFirst() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: false)
    let drifts = pan.pinched(1.05)
    #expect(pan.moved(by: CGPoint(x: 6, y: -8), acts: true) == [.scroll(CGPoint(x: 6, y: -8), .began)])
    let spreads = pan.pinched(1.6)
    #expect(!drifts)
    #expect(!spreads)
  }

  @Test("the next two fingers decide again")
  func decidesAgain() {
    var pan = TwoFingerPan()
    pan.began(rightEdge: false)
    _ = pan.moved(by: along, acts: true)
    _ = pan.lifted(cancelled: false, acts: true)
    let pinches = pan.pinched(0.85)
    #expect(pinches)
  }
}
