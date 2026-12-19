import EchoFront
import Testing

@testable import EchoMobile

struct ZoomWaitsTests {
  private let wait = TypingZoom.roomWait

  @Test("a zoom by hand, or one to type with the keyboard's room known, waits for nothing and asks at once")
  func noWait() {
    #expect(ZoomWaits.settling(at: 1, typing: false, roomComing: true, pastFit: true) == .none)
    #expect(ZoomWaits.settling(at: 1, typing: true, roomComing: false, pastFit: true) == .none)
    #expect(ZoomWaits.none.asksAtOnce)
  }

  @Test("a zoom to type past Fit asks only once the keyboard's room comes, or the wait runs out")
  func typingPastFit() {
    var waits = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: true)
    #expect(!waits.asksAtOnce)
    let early = waits.step(at: 1 + wait / 2, roomComing: true)
    #expect(!early)
    let due = waits.step(at: 1 + wait, roomComing: true)
    #expect(due)
    #expect(waits == .none)
    let after = waits.step(at: 1 + wait * 2, roomComing: false)
    #expect(!after)
  }

  @Test("the keyboard's room coming asks the Mac at the next refresh, not once the wait runs out")
  func roomCame() {
    var waits = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: true)
    let came = waits.step(at: 1 + wait / 4, roomComing: false)
    #expect(came)
    #expect(waits == .none)
  }

  @Test("a zoom to type back to Fit asks at once")
  func typingToFit() {
    let waits = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: false)
    #expect(waits.asksAtOnce)
  }

  @Test("aimed again, the zoom asks now unless it still waits to ask for the keyboard's room")
  func reaimed() {
    var waiting = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: true)
    let held = waiting.reaimed(roomComing: true)
    #expect(!held)
    #expect(waiting.ask == 1 + wait)
    let known = waiting.reaimed(roomComing: false)
    #expect(known)
    #expect(waiting.ask == nil)
    var none = ZoomWaits.none
    let asks = none.reaimed(roomComing: true)
    #expect(asks)
  }
}
