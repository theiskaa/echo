import EchoWire
import Testing

@testable import EchoMobile

struct DisplayFenceTests {
  @Test("while a display is awaited, the pointer and a press go nowhere, and keys and text still go")
  func positionsWait() throws {
    var fence = DisplayFence()
    fence.awaitDisplay()
    let move = InputMessage.pointer(try #require(Pointer(x: 100, y: 200, buttons: [])))
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 10, y: 10)))
    let key = InputMessage.key(try #require(Key(code: 0, down: true, modifiers: [])))
    let text = InputMessage.text(try #require(TypedText("a")))
    let went = [move, down, key, text].map { fence.passes($0) }
    #expect(went == [false, false, true, true])
    fence.displayShown()
    let moved = fence.passes(move)
    #expect(moved)
  }

  @Test("a press held back while a display was awaited never lets its button up, and one that went before does")
  func heldBackPressStaysDown() throws {
    var fence = DisplayFence()
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 10, y: 10)))
    let up = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 10, y: 10)))
    let secondary = (
      down: InputMessage.click(try #require(Click(button: Click.secondary, down: true, count: 1, x: 10, y: 10))),
      up: InputMessage.click(try #require(Click(button: Click.secondary, down: false, count: 1, x: 10, y: 10)))
    )
    var went = [fence.passes(secondary.down)]
    fence.awaitDisplay()
    went += [fence.passes(down), fence.passes(secondary.up)]
    fence.displayShown()
    went += [fence.passes(up), fence.passes(down), fence.passes(up)]
    #expect(went == [true, false, true, false, true, true])
  }

  @Test("a scroll waits while a display is awaited, but its end goes, so one begun before never stays open")
  func scrollEndsGo() {
    var fence = DisplayFence()
    fence.awaitDisplay()
    let scrolls = [
      Scroll(dx: 0, dy: 100, lines: false, phase: .changed, momentum: .none),
      Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none),
      Scroll(dx: 0, dy: 0, lines: false, phase: .cancelled, momentum: .none),
      Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended),
    ]
    let went = scrolls.map { fence.passes(.scroll($0)) }
    #expect(went == [false, true, true, true])
  }
}
