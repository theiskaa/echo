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

  @Test("the arm window and the drag's grace are both 350 ms, the middle of the trials weighed, until measured")
  func trialTimes() {
    #expect(PadDrag.armWindow == .milliseconds(350))
    #expect(PadDrag.grace == .milliseconds(350))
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

  @Test("the pad shows the button down only while it is: carried, through the grace with its end, or locked")
  func shown() {
    var drag = PadDrag()
    drag.clicked(arms: true, at: .zero)
    _ = drag.landed(at: .milliseconds(100))
    let paused = drag.shown
    drag.committed()
    let carried = drag.shown
    _ = drag.lifted(locks: false, at: .seconds(1))
    let grace = drag.shown
    _ = drag.woke(at: .seconds(1) + PadDrag.grace)
    let dropped = drag.shown
    #expect(paused == .free)
    #expect(carried == .carried)
    #expect(grace == .grace(ends: .seconds(1) + PadDrag.grace))
    #expect(dropped == .free)
  }

  @Test("the lock is said while it holds the button, a finger on it or none, and never for the grace")
  func lockedIsSaid() {
    var drag = PadDrag()
    drag.committed()
    let dragging = drag.locked
    _ = drag.lifted(locks: true, at: .seconds(1))
    let lifted = (drag.locked, drag.shown)
    _ = drag.landed(at: .seconds(2))
    let back = drag.locked
    var graced = PadDrag()
    graced.committed()
    _ = graced.lifted(locks: false, at: .seconds(1))
    #expect(!dragging)
    #expect(lifted == (true, .locked))
    #expect(back)
    #expect(!graced.locked)
  }

  @Test("which press a finger carries: the single hold's, a drag's first stroke, or a finger back on it")
  func pressCarried() {
    var hold = PadDrag()
    hold.pressed()
    var drag = PadDrag()
    drag.committed()
    let first = drag.press
    _ = drag.lifted(locks: false, at: .zero)
    let lifted = drag.press
    _ = drag.landed(at: .milliseconds(100))
    #expect(hold.press == .hold)
    #expect(first == .drag)
    #expect(lifted == nil)
    #expect(drag.press == .regrip)
  }

  @Test("a drag started with no finger is held by the lock until a tap drops it")
  func startedByAction() {
    var drag = PadDrag()
    drag.clicked(arms: true, at: .zero)
    drag.startedByAction()
    let held = (drag.holds, drag.locked, drag.deadline)
    let role = drag.landed(at: .milliseconds(100))
    _ = drag.lifted(locks: false, at: .milliseconds(150))
    let tap = drag.tapped()
    #expect(held == (true, true, nil))
    #expect(role == .regrip)
    #expect(tap == .drops)
    #expect(!drag.holds)
  }
}
