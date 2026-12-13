import Testing

@testable import EchoMobile

/// The pad's button across strokes, on a clock the test moves.
struct PadDragTests {
  @Test("a tap arms the next touch only within the window, and anything going between disarms it")
  func arming() {
    var drag = PadDrag()
    drag.clicked(arms: true, at: .zero)
    let inWindow = drag.landed(at: PadDrag.armWindow)
    drag.clicked(arms: true, at: .zero)
    let late = drag.landed(at: PadDrag.armWindow + .milliseconds(1))
    drag.clicked(arms: true, at: .zero)
    drag.disarm()
    let disarmed = drag.landed(at: .milliseconds(100))
    drag.clicked(arms: false, at: .zero)
    let corner = drag.landed(at: .milliseconds(100))
    #expect([inWindow, late, disarmed, corner] == [.armed, .free, .free, .free])
  }

  @Test("a drag's lift keeps the button for the grace, a finger back in it carries the press on, and its end drops")
  func graceAndRegrip() {
    var drag = PadDrag()
    drag.committed()
    let liftDrops = drag.lifted(locks: false, at: .seconds(1))
    let grace = drag.deadline
    let role = drag.landed(at: .seconds(1) + .milliseconds(100))
    drag.moved()
    let carried = drag.deadline
    let secondLiftDrops = drag.lifted(locks: false, at: .seconds(2))
    let early = drag.woke(at: .seconds(2) + .milliseconds(100))
    let ends = drag.woke(at: .seconds(2) + PadDrag.grace)
    #expect(!liftDrops)
    #expect(grace == .seconds(1) + PadDrag.grace)
    #expect(role == .regrip)
    #expect(carried == nil)
    #expect(!secondLiftDrops)
    #expect(!early)
    #expect(ends)
    #expect(!drag.holds)
    #expect(drag.deadline == nil)
  }

  @Test("a still tap in the grace drops and clicks nothing, and a still touch that stays drops once, after both waits")
  func stillInGrace() {
    var tapped = PadDrag()
    tapped.committed()
    _ = tapped.lifted(locks: false, at: .zero)
    _ = tapped.landed(at: .milliseconds(50))
    let tap = tapped.tapped()
    var staying = PadDrag()
    staying.committed()
    _ = staying.lifted(locks: false, at: .zero)
    _ = staying.landed(at: .milliseconds(200))
    let ends = Duration.milliseconds(200) + OneFinger.tapTime
    let deadline = staying.deadline
    let atGrace = staying.woke(at: PadDrag.grace)
    let atEnd = staying.woke(at: ends)
    let after = staying.woke(at: ends + .milliseconds(10))
    #expect(tap == .drops)
    #expect(!tapped.holds)
    #expect(deadline == ends)
    #expect([atGrace, atEnd, after] == [false, true, false])
  }

  @Test("the single hold lets go at once on its lift, still or moved, and only a moved one locks")
  func singleHold() {
    var still = PadDrag()
    still.pressed()
    let stillDrops = still.lifted(locks: true, at: .zero)
    var moved = PadDrag()
    moved.pressed()
    moved.moved()
    let movedDrops = moved.lifted(locks: false, at: .zero)
    var locked = PadDrag()
    locked.pressed()
    locked.moved()
    let lockedDrops = locked.lifted(locks: true, at: .zero)
    #expect([stillDrops, movedDrops, lockedDrops] == [true, true, false])
    #expect(locked.deadline == nil)
  }

  @Test("with the lock on a moved drag holds until a tap, however long, and a touch back carries it on")
  func lock() {
    var drag = PadDrag()
    drag.committed()
    let liftDrops = drag.lifted(locks: true, at: .zero)
    let waits = drag.deadline
    let role = drag.landed(at: .seconds(5))
    let backWaits = drag.deadline
    let stillLiftDrops = drag.lifted(locks: true, at: .seconds(6))
    _ = drag.landed(at: .seconds(7))
    let tap = drag.tapped()
    #expect(!liftDrops)
    #expect(waits == nil)
    #expect(role == .regrip)
    #expect(backWaits == nil)
    #expect(!stillLiftDrops)
    #expect(tap == .drops)
  }

  @Test("a let go drops a held button once and forgets the armed tap")
  func letGo() {
    var drag = PadDrag()
    drag.committed()
    let first = drag.letGo()
    let second = drag.letGo()
    drag.clicked(arms: true, at: .zero)
    _ = drag.letGo()
    let role = drag.landed(at: .milliseconds(10))
    #expect(first)
    #expect(!second)
    #expect(role == .free)
  }
}
