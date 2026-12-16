import EchoWire
import Testing

@testable import EchoHost

struct InputStateTests {
  @Test("what is still down is let go: keys first, then buttons")
  func held() throws {
    var state = InputState()
    state.note(.key(try #require(Key(code: 55, down: true, modifiers: .command))))
    state.note(.key(try #require(Key(code: 1, down: true, modifiers: .command))))
    state.note(.key(try #require(Key(code: 1, down: false, modifiers: .command))))
    state.note(.click(try #require(Click(button: 0, down: true, count: 1, x: 5, y: 6))))
    #expect(state.held.keys == [55])
    #expect(state.held.buttons == [0])
  }

  @Test("a key going down again while held is a repeat, and clicks carry the modifiers of the last key")
  func repeatAndModifiers() throws {
    var state = InputState()
    let down = try #require(Key(code: 0, down: true, modifiers: .shift))
    let first = state.note(.key(down))
    let again = state.note(.key(down))
    #expect(!first)
    #expect(again)
    #expect(state.modifiers == .shift)
  }

  @Test("a system action changes no modifier held, so the click after it carries only the viewer's")
  func systemAction() throws {
    var state = InputState()
    state.note(.key(try #require(Key(code: 56, down: true, modifiers: .shift))))
    state.note(.systemAction(SystemActionRequest(.missionControl)))
    #expect(state.modifiers == .shift)
    #expect(state.held.keys == [56])
  }

  @Test("a drag of the other buttons goes as the lowest of them held, and the middle when none is")
  func otherButton() throws {
    var state = InputState()
    #expect(state.otherButton == Click.middle)
    state.note(.click(try #require(Click(button: 4, down: true, count: 1, x: 0, y: 0))))
    state.note(.click(try #require(Click(button: 3, down: true, count: 1, x: 0, y: 0))))
    state.note(.click(try #require(Click(button: Click.primary, down: true, count: 1, x: 0, y: 0))))
    #expect(state.otherButton == 3)
  }
}
