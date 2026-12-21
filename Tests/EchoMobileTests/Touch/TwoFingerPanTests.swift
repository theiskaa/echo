import CoreGraphics
import Testing

@testable import EchoMobile

struct TwoFingerPanTests {
  private let along = CGPoint(x: 0, y: -20)

  // Two fingers 100 points apart landed, at no time.
  private func landed() -> TwoFingerPan {
    var pan = TwoFingerPan()
    pan.paired()
    pan.sampled(middle: .zero, spread: 100, at: .zero)
    return pan
  }

  // Two fingers that travelled together far enough to scroll, and began to move.
  private func travelled() -> TwoFingerPan {
    var pan = landed()
    pan.sampled(middle: CGPoint(x: 0, y: -12), spread: 100, at: .milliseconds(16))
    pan.began(rightEdge: false)
    return pan
  }

  @Test("two fingers that move before they spread scroll the Mac, half the travel held so far going first")
  func scrolls() {
    var pan = landed()
    pan.began(rightEdge: false)
    pan.sampled(middle: CGPoint(x: 0, y: -4), spread: 100, at: .milliseconds(8))
    #expect(pan.moved(by: CGPoint(x: 0, y: -4), acts: true).isEmpty)
    pan.sampled(middle: CGPoint(x: 0, y: -12), spread: 100, at: .milliseconds(16))
    #expect(pan.moved(by: CGPoint(x: 0, y: -8), acts: true) == [.scroll(CGPoint(x: 0, y: -6), .began)])
    #expect(pan.moved(by: along, acts: true) == [.scroll(CGPoint(x: 0, y: -23), .changed)])
    let lifted = pan.lifted(cancelled: false, acts: true)
    #expect(lifted == [.scroll(CGPoint(x: 0, y: -3), .changed), .scroll(.zero, .ended)])
  }

  @Test("the held travel catches up over the next steps and the scroll ends where the fingers did")
  func catchesUp() {
    var pan = travelled()
    var steps = pan.moved(by: CGPoint(x: 0, y: -40), acts: true)
    for _ in 1...6 {
      steps += pan.moved(by: .zero, acts: true)
    }
    steps += pan.lifted(cancelled: false, acts: true)
    let sent = steps.compactMap { step -> CGFloat? in
      guard case .scroll(let travel, _) = step else {
        return nil
      }
      return travel.y
    }
    #expect(sent.reduce(0, +) == -40)
    #expect(sent.allSatisfy { $0 >= -20 })
  }

  @Test("until the count of fingers has settled nothing begins, and half what they moved meanwhile goes first")
  func waitsForTheCount() {
    var pan = travelled()
    #expect(pan.moved(by: along, acts: false).isEmpty)
    #expect(pan.moved(by: along, acts: false).isEmpty)
    #expect(pan.moved(by: along, acts: true) == [.scroll(CGPoint(x: 0, y: -30), .began)])
  }

  @Test("two fingers that flick and lift before the count settled scroll all they moved as they lift, unless cancelled")
  func quickFlick() {
    var pan = travelled()
    _ = pan.moved(by: along, acts: false)
    let half = CGPoint(x: 0, y: -10)
    let lifted = pan.lifted(cancelled: false, acts: true)
    #expect(lifted == [.scroll(half, .began), .scroll(half, .changed), .scroll(.zero, .ended)])
    pan = travelled()
    _ = pan.moved(by: along, acts: false)
    #expect(pan.lifted(cancelled: true, acts: true).isEmpty)
  }

  @Test("a third finger ends the scroll with none of its held travel, and the next two-finger scroll works")
  func thirdFinger() {
    var pan = travelled()
    _ = pan.moved(by: along, acts: true)
    #expect(pan.thirdFinger() == [.scroll(.zero, .ended)])
    #expect(pan.moved(by: along, acts: true).isEmpty)
    #expect(pan.lifted(cancelled: false, acts: true).isEmpty)
    pan.paired()
    pan.sampled(middle: .zero, spread: 100, at: .seconds(1))
    pan.sampled(middle: along, spread: 100, at: .seconds(1) + .milliseconds(16))
    pan.began(rightEdge: false)
    #expect(pan.moved(by: along, acts: true) == [.scroll(CGPoint(x: 0, y: -10), .began)])
  }

  @Test("a third finger landing before the two began anything leaves nothing of theirs to go, also as they lift")
  func thirdFingerFirst() {
    var pan = travelled()
    _ = pan.moved(by: along, acts: false)
    #expect(pan.thirdFinger().isEmpty)
    #expect(pan.moved(by: along, acts: true).isEmpty)
    #expect(pan.lifted(cancelled: false, acts: true).isEmpty)
  }

  @Test("two fingers landing at the right edge swipe for Notification Center, from where they began to move")
  func notificationCenter() {
    var pan = landed()
    let left = CGPoint(x: -30, y: 0)
    pan.began(rightEdge: true)
    #expect(pan.moved(by: left, acts: false).isEmpty)
    #expect(pan.moved(by: left, acts: true) == [.swipeBegan, .swipeMoved(CGPoint(x: -60, y: 0))])
    #expect(pan.moved(by: left, acts: true) == [.swipeMoved(CGPoint(x: -90, y: 0))])
    #expect(pan.lifted(cancelled: false, acts: true) == [.swipeEnded])
  }

  @Test("fingers that lean to a pinch keep leaning as they drift, until their samples tell a pinch or a scroll")
  func leanHolds() {
    var pan = landed()
    pan.sampled(middle: .zero, spread: 108, at: .milliseconds(58))
    #expect(pan.leans)
    pan.sampled(middle: CGPoint(x: 0, y: 9), spread: 108, at: .milliseconds(66))
    #expect(pan.pinches == nil)
    #expect(pan.leans)
    pan.sampled(middle: CGPoint(x: 0, y: 9), spread: 120, at: .milliseconds(74))
    #expect(pan.pinches == true)
  }

  @Test("fingers spreading as they land tell no pinch until they settle, and a pinch counts from where they settled")
  func settlesFirst() {
    var pan = landed()
    pan.sampled(middle: .zero, spread: 112, at: .milliseconds(20))
    #expect(pan.pinches == nil)
    pan.sampled(middle: .zero, spread: 112, at: .milliseconds(50))
    #expect(pan.pinches == nil)
    pan.sampled(middle: CGPoint(x: 0, y: -12), spread: 115, at: .milliseconds(60))
    #expect(pan.pinches == false)
  }

  @Test("two fingers swiping in from the right edge never pinch, however they spread")
  func edgeNeverPinches() {
    var pan = landed()
    pan.began(rightEdge: true)
    pan.sampled(middle: .zero, spread: 150, at: .milliseconds(16))
    #expect(pan.pinches == false)
  }

  @Test("two fingers that spread first pinch, and scroll nothing however far they then move")
  func pinches() {
    var pan = landed()
    pan.sampled(middle: .zero, spread: 150, at: .milliseconds(66))
    #expect(pan.pinches == true)
    pan.began(rightEdge: true)
    #expect(pan.moved(by: CGPoint(x: -80, y: 0), acts: true).isEmpty)
    #expect(pan.lifted(cancelled: true, acts: true).isEmpty)
  }

  @Test("two fingers that move together scroll, and neither a drift apart nor a later spread switches it")
  func travelFirst() {
    var pan = landed()
    pan.sampled(middle: CGPoint(x: 6, y: -8), spread: 105, at: .milliseconds(16))
    #expect(pan.pinches == false)
    pan.sampled(middle: CGPoint(x: 6, y: -8), spread: 160, at: .milliseconds(32))
    #expect(pan.pinches == false)
  }

  @Test("when one sample shows both, the one further past its mark decides")
  func race() {
    var spreads = landed()
    spreads.sampled(middle: CGPoint(x: 0, y: 12), spread: 125, at: .milliseconds(66))
    #expect(spreads.pinches == true)
    var travels = landed()
    travels.sampled(middle: CGPoint(x: 0, y: 30), spread: 112, at: .milliseconds(66))
    #expect(travels.pinches == false)
  }

  @Test("the next two fingers decide again")
  func decidesAgain() {
    var pan = travelled()
    _ = pan.moved(by: along, acts: true)
    _ = pan.lifted(cancelled: false, acts: true)
    pan.paired()
    #expect(pan.pinches == nil)
    pan.sampled(middle: .zero, spread: 100, at: .seconds(1))
    pan.sampled(middle: .zero, spread: 85, at: .seconds(1) + .milliseconds(66))
    #expect(pan.pinches == true)
  }

  @Test("where two fingers scroll nothing, only their spread decides")
  func spreadAloneWhereNothingScrolls() {
    var pan = landed()
    pan.sampled(middle: CGPoint(x: 0, y: 40), spread: 105, at: .milliseconds(66), scrolls: false)
    #expect(pan.pinches == nil)
    pan.sampled(middle: CGPoint(x: 0, y: 40), spread: 130, at: .milliseconds(82), scrolls: false)
    #expect(pan.pinches == true)
  }

  @Test("the lift's speed comes from the fingers' own last samples")
  func liftSpeed() {
    var pan = landed()
    for frame in 1...6 {
      pan.sampled(middle: CGPoint(x: 0, y: -10 * CGFloat(frame)), spread: 100, at: .milliseconds(10 * frame))
    }
    let speed = pan.speed(at: .milliseconds(60))
    #expect(abs(speed.y + 1_000) < 1)
    #expect(pan.speed(at: .milliseconds(200)) == .zero)
  }
}
