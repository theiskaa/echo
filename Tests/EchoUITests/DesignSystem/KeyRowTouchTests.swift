import Testing

@testable import EchoUI

struct KeyRowTouchTests {
  @Test("a tap in a scrolling middle tells the landing, then presses and lifts at the lift")
  func tap() {
    var touch = KeyRowTouch()
    #expect(touch.land(.tab, moving: false, cut: false) == [.landed(.tab)])
    let (events, reveal) = touch.lift()
    #expect(events == [.press(.tab), .lift(.tab)])
    #expect(reveal == nil)
  }

  @Test("a finger that stays presses at the hold, keeps the middle still, and lifts at the lift")
  func hold() {
    var touch = KeyRowTouch()
    _ = touch.land(.delete, moving: false, cut: false)
    #expect(touch.stayed() == [.press(.delete)])
    #expect(touch.holds)
    #expect(touch.lift().events == [.lift(.delete)])
    #expect(!touch.holds)
  }

  @Test("a touch the scroll takes sends a cancel, before or after the hold")
  func scrollTakes() {
    var touch = KeyRowTouch()
    _ = touch.land(.tab, moving: false, cut: false)
    #expect(touch.end() == [.cancel(.tab)])
    _ = touch.land(.tab, moving: false, cut: false)
    _ = touch.stayed()
    #expect(touch.end() == [.cancel(.tab)])
  }

  @Test("a touch on a middle still moving only stops it")
  func stopsTheScroll() {
    var touch = KeyRowTouch()
    #expect(touch.land(.tab, moving: true, cut: false).isEmpty)
    #expect(touch.stayed().isEmpty)
    #expect(touch.lift().events.isEmpty)
  }

  @Test("a tap on a cut key brings it into view and presses nothing")
  func cutKey() {
    var touch = KeyRowTouch()
    #expect(touch.land(.paste, moving: false, cut: true).isEmpty)
    #expect(touch.stayed().isEmpty)
    let (events, reveal) = touch.lift()
    #expect(events.isEmpty)
    #expect(reveal == .paste)
  }

  @Test("a lift after the touch ended sends nothing more")
  func liftAfterEnd() {
    var touch = KeyRowTouch()
    _ = touch.land(.tab, moving: false, cut: false)
    _ = touch.end()
    #expect(touch.lift().events.isEmpty)
  }
}
