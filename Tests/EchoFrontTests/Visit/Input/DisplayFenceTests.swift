import EchoWire
import Testing

@testable import EchoFront

struct DisplayFenceTests {
  @Test("while a display is awaited, the pointer and a press go nowhere, and keys and text still go")
  func positionsWait() throws {
    var fence = DisplayFence()
    fence.awaitDisplay()
    let move = InputMessage.pointer(try #require(Pointer(x: 100, y: 200, buttons: [])))
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 10, y: 10)))
    let key = InputMessage.key(try #require(Key(code: 0, down: true, modifiers: [])))
    let text = InputMessage.text(try #require(TypedText("a")))
    let went = [move, down, key, text].map { fence.admit($0) != nil }
    #expect(went == [false, false, true, true])
    fence.displayShown()
    let moved = fence.admit(move) != nil
    #expect(moved)
  }

  @Test("Look Up, which acts where the pointer is, waits while a display is awaited, and other system actions go")
  func lookUpWaits() {
    var fence = DisplayFence()
    fence.awaitDisplay()
    let lookUp = InputMessage.systemAction(SystemActionRequest(.lookUp))
    let missionControl = InputMessage.systemAction(SystemActionRequest(.missionControl))
    #expect(fence.admit(lookUp) == nil)
    #expect(fence.admit(missionControl) != nil)
    fence.displayShown()
    #expect(fence.admit(lookUp) != nil)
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
    var went = [fence.admit(secondary.down) != nil]
    fence.awaitDisplay()
    went += [fence.admit(down) != nil, fence.admit(secondary.up) != nil]
    fence.displayShown()
    went += [fence.admit(up) != nil, fence.admit(down) != nil, fence.admit(up) != nil]
    #expect(went == [true, false, true, false, true, true])
  }

  @Test("a scroll waits while a display is awaited, but the end of one begun before goes, so it never stays open")
  func scrollEndsGo() {
    var fence = DisplayFence()
    let began = [
      Scroll(dx: 0, dy: 100, lines: false, phase: .began, momentum: .none),
      Scroll(dx: 0, dy: 100, lines: false, phase: .none, momentum: .began),
    ]
    let opened = began.map { fence.admit(.scroll($0)) != nil }
    fence.awaitDisplay()
    let scrolls = [
      Scroll(dx: 0, dy: 100, lines: false, phase: .changed, momentum: .none),
      Scroll(dx: 0, dy: 100, lines: false, phase: .none, momentum: .changed),
      Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none),
      Scroll(dx: 0, dy: 0, lines: false, phase: .cancelled, momentum: .none),
      Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended),
    ]
    let went = scrolls.map { fence.admit(.scroll($0)) != nil }
    #expect(opened == [true, true])
    #expect(went == [false, false, true, false, true])
  }

  @Test("a scroll whose beginning waited for a display never steps or ends, even once the display shows")
  func heldBackScrollNeverEnds() {
    var fence = DisplayFence()
    fence.awaitDisplay()
    let began = fence.admit(.scroll(Scroll(dx: 0, dy: 100, lines: false, phase: .began, momentum: .none))) != nil
    fence.displayShown()
    let scrolls = [
      Scroll(dx: 0, dy: 100, lines: false, phase: .changed, momentum: .none),
      Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none),
      Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended),
    ]
    let went = scrolls.map { fence.admit(.scroll($0)) != nil }
    #expect(!began)
    #expect(went == [false, false, false])
  }

  @Test("a press held back is no longer held in the pointer's moves once the display shows")
  func heldBackPressLeavesMoves() throws {
    var fence = DisplayFence()
    fence.awaitDisplay()
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 10, y: 10)))
    _ = fence.admit(down)
    fence.displayShown()
    let drag = InputMessage.pointer(try #require(Pointer(x: 100, y: 200, buttons: [.left, .right])))
    guard case .pointer(let moved) = fence.admit(drag) else {
      Issue.record("the move never went")
      return
    }
    #expect(moved.buttons == [.right])
  }

  @Test("a let go forgets the presses held back, so the next press's release goes")
  func letGoForgetsHeldBack() throws {
    var fence = DisplayFence()
    let down = InputMessage.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 10, y: 10)))
    let up = InputMessage.click(try #require(Click(button: Click.primary, down: false, count: 1, x: 10, y: 10)))
    fence.awaitDisplay()
    _ = fence.admit(down)
    fence.letGo()
    fence.displayShown()
    let went = [fence.admit(down) != nil, fence.admit(up) != nil]
    #expect(went == [true, true])
  }
}
