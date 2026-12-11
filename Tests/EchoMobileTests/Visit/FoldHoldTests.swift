import EchoUI
import Testing

@testable import EchoMobile

struct FoldHoldTests {
  private let folds: [FoldHold.Fold] = [.closed, .half, .open]

  @Test("a hinge whose fold changes holds the viewport until the new fold has stayed 300 ms")
  func changeHolds() {
    for from in folds {
      for to in folds where to != from {
        var hold = FoldHold()
        hold.hinge(from, at: .seconds(1))
        hold.hinge(to, at: .seconds(2))
        #expect(hold.left(at: .seconds(2) + FoldHold.still - .milliseconds(1)) == .milliseconds(1))
        #expect(hold.left(at: .seconds(2) + FoldHold.still) == nil)
      }
    }
  }

  @Test("a still hinge, sending the same fold again and again, holds nothing")
  func stillHingeHoldsNothing() {
    for fold in folds {
      var hold = FoldHold()
      for step in 0..<30 {
        hold.hinge(fold, at: .milliseconds(step * 33))
        #expect(hold.left(at: .milliseconds(step * 33)) == nil)
      }
    }
  }

  @Test("updates at the new fold, as a hinge sends at rest, end the hold 300 ms after the fold changed")
  func restingUpdatesDontExtend() {
    var hold = FoldHold()
    hold.hinge(.open, at: .zero)
    hold.hinge(.half, at: .seconds(1))
    for step in 1..<20 {
      hold.hinge(.half, at: .seconds(1) + .milliseconds(step * 50))
    }
    #expect(hold.left(at: .seconds(1) + FoldHold.still) == nil)
  }

  @Test("open, half, open holds until 300 ms after the last change")
  func hesitantFold() {
    var hold = FoldHold()
    hold.hinge(.open, at: .zero)
    hold.hinge(.half, at: .milliseconds(100))
    hold.hinge(.open, at: .milliseconds(250))
    #expect(hold.left(at: .milliseconds(500)) != nil)
    #expect(hold.left(at: .milliseconds(550)) == nil)
  }

  @Test("a room that changes while held holds until it has stayed as it is, and one that changes after holds nothing")
  func roomChanges() {
    var hold = FoldHold()
    hold.hinge(.open, at: .zero)
    hold.hinge(.closed, at: .seconds(1))
    hold.laidOut(window: false, at: .seconds(1.2))
    #expect(hold.left(at: .seconds(1.2) + Motion.roomSettle - .milliseconds(1)) == .milliseconds(1))
    #expect(hold.left(at: .seconds(1.2) + Motion.roomSettle) == nil)
    hold.laidOut(window: false, at: .seconds(5))
    #expect(hold.left(at: .seconds(5)) == nil)
  }

  @Test("with a hinge a window that changes size holds until the stage has stayed, before a fold or long after")
  func windowChanges() {
    var hold = FoldHold()
    hold.hinge(.open, at: .zero)
    hold.laidOut(window: true, at: .seconds(1))
    #expect(hold.left(at: .seconds(1)) == Motion.roomSettle)
    hold.hinge(.closed, at: .seconds(1.1))
    hold.laidOut(window: false, at: .seconds(1.2))
    #expect(hold.left(at: .seconds(1.2)) == Motion.roomSettle)
    #expect(hold.left(at: .seconds(1.2) + Motion.roomSettle) == nil)
    hold.laidOut(window: true, at: .seconds(60))
    #expect(hold.left(at: .seconds(60)) == Motion.roomSettle)
  }

  @Test("no hinge, no hold: the first fold read, and the first after the hinge went, hold nothing")
  func noHinge() {
    var hold = FoldHold()
    hold.hinge(nil, at: .zero)
    hold.hinge(.half, at: .seconds(1))
    #expect(hold.left(at: .seconds(1)) == nil)
    hold.hinge(nil, at: .seconds(2))
    hold.hinge(.open, at: .seconds(3))
    #expect(hold.left(at: .seconds(3)) == nil)
    hold.laidOut(window: false, at: .seconds(3))
    #expect(hold.left(at: .seconds(3)) == nil)
    var none = FoldHold()
    none.laidOut(window: true, at: .seconds(1))
    #expect(none.left(at: .seconds(1)) == nil)
    hold.hinge(nil, at: .seconds(4))
    hold.laidOut(window: true, at: .seconds(5))
    #expect(hold.left(at: .seconds(5)) == nil)
  }
}
