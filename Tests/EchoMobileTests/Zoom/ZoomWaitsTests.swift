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

  @Test("a zoom to type past Fit holds and asks only once the keyboard's room comes or the wait runs out")
  func typingPastFit() {
    var waits = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: true)
    #expect(!waits.asksAtOnce)
    let early = waits.step(at: 1 + wait / 2, began: nil, roomComing: true)
    #expect(early == (asks: false, holds: true))
    let due = waits.step(at: 1 + wait, began: nil, roomComing: true)
    #expect(due == (asks: true, holds: false))
    #expect(waits == .none)
  }

  @Test("the keyboard's room coming ends the hold at once, though the ask still waits its time")
  func roomCame() {
    var waits = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: true)
    let came = waits.step(at: 1 + wait / 2, began: nil, roomComing: false)
    #expect(came == (asks: false, holds: false))
    #expect(waits.settle == nil)
    #expect(waits.ask == 1 + wait)
  }

  @Test("a zoom to type back to Fit holds but never asks")
  func typingToFit() {
    var waits = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: false)
    #expect(waits.asksAtOnce)
    let held = waits.step(at: 1, began: nil, roomComing: true)
    #expect(held == (asks: false, holds: true))
  }

  @Test("a settle already under way never holds again")
  func began() {
    var waits = ZoomWaits.settling(at: 1, typing: true, roomComing: true, pastFit: false)
    let stepped = waits.step(at: 1, began: 1, roomComing: true)
    #expect(stepped == (asks: false, holds: false))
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
