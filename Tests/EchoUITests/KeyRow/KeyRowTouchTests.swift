import CoreGraphics
import Testing

@testable import EchoUI

struct KeyRowTouchTests {
  @Test("a tap in a scrolling middle tells the landing, then presses and lifts at the lift")
  func tap() {
    var touch = KeyRowTouch()
    #expect(touch.land(.tab, moving: false, cut: false) == [.landed(.tab)])
    let (events, reveal) = touch.lift(.tab, moving: false, cut: false)
    #expect(events == [.press(.tab), .lift(.tab)])
    #expect(reveal == nil)
  }

  @Test("a quick tap whose landing wasn't seen still presses and lifts at the lift")
  func tapUnseen() {
    var touch = KeyRowTouch()
    #expect(touch.lift(.tab, moving: false, cut: false).events == [.press(.tab), .lift(.tab)])
    #expect(touch.end(.tab).isEmpty)
  }

  @Test("a lift unseen at its landing presses nothing while the middle moves, and brings a cut key into view")
  func liftUnseenMovingOrCut() {
    var touch = KeyRowTouch()
    #expect(touch.lift(.tab, moving: true, cut: false).events.isEmpty)
    let (events, reveal) = touch.lift(.paste, moving: false, cut: true)
    #expect(events.isEmpty)
    #expect(reveal == .paste)
  }

  @Test("a finger that stays on a modifier presses it at the hold and lifts it at the lift")
  func hold() {
    var touch = KeyRowTouch()
    _ = touch.land(.shift, moving: false, cut: false)
    #expect(touch.stayed(.shift) == [.press(.shift)])
    #expect(touch.lift(.shift, moving: false, cut: false).events == [.lift(.shift)])
  }

  @Test("a finger that rests on a key, then moves, scrolls: nothing is typed, and a modifier it put down comes up")
  func restThenScroll() {
    for key in [KeyRowKey.tab, .home, .paste, .shortcut("a")] {
      var touch = KeyRowTouch()
      _ = touch.land(key, moving: false, cut: false)
      #expect(touch.stayed(key).isEmpty)
      #expect(touch.end(key) == [.cancel(key)])
    }
    var modifier = KeyRowTouch()
    _ = modifier.land(.option, moving: false, cut: false)
    #expect(modifier.stayed(.option) == [.press(.option)])
    #expect(modifier.end(.option) == [.cancel(.option)])
  }

  @Test("a finger that stays on a key that repeats presses it at the hold, so it repeats, and lifts it at the lift")
  func holdRepeats() {
    for key in [KeyRowKey.forwardDelete, .pageUp, .pageDown, .delete, .left] {
      var touch = KeyRowTouch()
      _ = touch.land(key, moving: false, cut: false)
      #expect(touch.stayed(key) == [.press(key)])
      #expect(touch.lift(key, moving: false, cut: false).events == [.lift(key)])
    }
  }

  @Test("a scroll that takes a held key that repeats sends its up")
  func heldRepeatScrolls() {
    var touch = KeyRowTouch()
    _ = touch.land(.pageDown, moving: false, cut: false)
    _ = touch.stayed(.pageDown)
    #expect(touch.end(.pageDown) == [.cancel(.pageDown)])
  }

  @Test("a key that isn't a modifier taps at its lift however long the finger stayed")
  func longTap() {
    var touch = KeyRowTouch()
    _ = touch.land(.tab, moving: false, cut: false)
    #expect(touch.stayed(.tab).isEmpty)
    #expect(touch.lift(.tab, moving: false, cut: false).events == [.press(.tab), .lift(.tab)])
  }

  @Test("a second finger on another key leaves the first one's hold its own, so each lift sends its own key")
  func twoFingers() {
    var touch = KeyRowTouch()
    _ = touch.land(.shift, moving: false, cut: false)
    #expect(touch.stayed(.shift) == [.press(.shift)])
    #expect(touch.land(.tab, moving: false, cut: false) == [.landed(.tab)])
    #expect(touch.lift(.tab, moving: false, cut: false).events == [.press(.tab), .lift(.tab)])
    #expect(touch.lift(.shift, moving: false, cut: false).events == [.lift(.shift)])
  }

  @Test("a touch the scroll takes sends a cancel, before or after the hold")
  func scrollTakes() {
    var touch = KeyRowTouch()
    _ = touch.land(.tab, moving: false, cut: false)
    #expect(touch.end(.tab) == [.cancel(.tab)])
    _ = touch.land(.shift, moving: false, cut: false)
    _ = touch.stayed(.shift)
    #expect(touch.end(.shift) == [.cancel(.shift)])
  }

  @Test("a touch on a middle still moving only stops it")
  func stopsTheScroll() {
    var touch = KeyRowTouch()
    #expect(touch.land(.tab, moving: true, cut: false).isEmpty)
    #expect(touch.stayed(.tab).isEmpty)
    #expect(touch.lift(.tab, moving: false, cut: false).events.isEmpty)
  }

  @Test("a tap on a cut key brings it into view and presses nothing")
  func cutKey() {
    var touch = KeyRowTouch()
    #expect(touch.land(.paste, moving: false, cut: true).isEmpty)
    #expect(touch.stayed(.paste).isEmpty)
    let (events, reveal) = touch.lift(.paste, moving: false, cut: true)
    #expect(events.isEmpty)
    #expect(reveal == .paste)
  }

  @Test("a hold of ⌘ that opened the commands slides to one past its button's edge, and the slide tells the lift")
  func holdSlidesToACommand() {
    var touch = KeyRowTouch()
    let near = CGPoint(x: 200, y: 10)
    let over = CGPoint(x: 200, y: -110)
    #expect(touch.land(.command, moving: false, cut: false) == [.landed(.command)])
    #expect(touch.stayed(.command) == [.press(.command)])
    #expect(touch.slide(.command, to: near, panel: true) == [.moved(.command, near)])
    #expect(touch.end(.command).isEmpty)
    #expect(touch.slide(.command, to: over, panel: true) == [.moved(.command, over)])
    #expect(touch.slid(.command, lifted: true) == [.lift(.command)])
    #expect(touch.phases.isEmpty)
  }

  @Test("a slide that lifts on ⌘'s button tells its lift once, whichever of the two tells first")
  func slideLiftsOnce() {
    var buttonFirst = KeyRowTouch()
    _ = buttonFirst.land(.command, moving: false, cut: false)
    _ = buttonFirst.stayed(.command)
    _ = buttonFirst.slide(.command, to: .zero, panel: true)
    #expect(buttonFirst.lift(.command, moving: false, cut: false).events.isEmpty)
    #expect(buttonFirst.end(.command).isEmpty)
    #expect(buttonFirst.slid(.command, lifted: true) == [.lift(.command)])
    var slideFirst = KeyRowTouch()
    _ = slideFirst.land(.command, moving: false, cut: false)
    _ = slideFirst.stayed(.command)
    _ = slideFirst.slide(.command, to: .zero, panel: true)
    #expect(slideFirst.slid(.command, lifted: true) == [.lift(.command)])
    #expect(slideFirst.lift(.command, moving: false, cut: false).events.isEmpty)
    #expect(slideFirst.end(.command).isEmpty)
    #expect(slideFirst.phases.isEmpty)
  }

  @Test("the middle stands still under a finger holding ⌘ while the commands are open, and not once it lifts")
  func holdKeepsTheMiddleStill() {
    var touch = KeyRowTouch()
    _ = touch.land(.command, moving: false, cut: false)
    #expect(!touch.holds)
    _ = touch.stayed(.command)
    #expect(touch.holds)
    _ = touch.slide(.command, to: .zero, panel: true)
    #expect(touch.holds)
    _ = touch.slid(.command, lifted: true)
    #expect(!touch.holds)
  }

  @Test("a slide to a command the system takes picks none")
  func slideTaken() {
    var touch = KeyRowTouch()
    _ = touch.land(.command, moving: false, cut: false)
    _ = touch.stayed(.command)
    _ = touch.slide(.command, to: .zero, panel: true)
    #expect(touch.slid(.command, lifted: false) == [.cancel(.command)])
    #expect(touch.end(.command).isEmpty)
  }

  @Test("before the commands open, a finger moving on a held ⌘ tells where it is, and the scroll can still take it")
  func slideBeforeThePanel() {
    var touch = KeyRowTouch()
    _ = touch.land(.command, moving: false, cut: false)
    #expect(touch.slide(.command, to: .zero, panel: false).isEmpty)
    _ = touch.stayed(.command)
    #expect(touch.slide(.command, to: .zero, panel: false) == [.moved(.command, .zero)])
    #expect(touch.end(.command) == [.cancel(.command)])
    #expect(touch.slid(.command, lifted: true).isEmpty)
  }
}
