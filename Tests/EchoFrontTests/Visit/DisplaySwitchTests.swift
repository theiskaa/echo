import EchoWire
import Testing

@testable import EchoFront

/// A display switch, until the start of its newest viewport answers it.
struct DisplaySwitchTests {
  private static func start(of display: UInt32, answers: UInt32) -> StreamStarted {
    StreamStarted(generation: 1, display: display, width: 64, height: 64, answers: answers)
  }

  @Test("a switch whose viewport went out is answered only by a start of that viewport or a later one")
  func answeredByItsAsk() {
    var change = DisplaySwitch(to: 2)
    change.told(3)
    #expect(!change.answered(by: nil))
    #expect(!change.answered(by: Self.start(of: 2, answers: 2)))
    #expect(change.answered(by: Self.start(of: 2, answers: 3)))
    #expect(change.answered(by: Self.start(of: 2, answers: 4)))
    #expect(!change.isOver(start: Self.start(of: 1, answers: 3), drawn: 1))
    #expect(change.isOver(start: Self.start(of: 2, answers: 3), drawn: nil))
  }

  @Test("a start of the display asked for that answers an older viewport, as B before C and B again, never ends it")
  func olderAskIgnored() {
    var change = DisplaySwitch(to: 2)
    change.told(1)
    change.told(3)
    #expect(!change.answered(by: Self.start(of: 2, answers: 1)))
    #expect(!change.isOver(start: Self.start(of: 2, answers: 1), drawn: 2))
    #expect(change.isOver(start: Self.start(of: 2, answers: 3), drawn: 2))
  }

  @Test("asks are compared as serial numbers, so one counted past the largest still answers a switch before it")
  func wraps() {
    var change = DisplaySwitch(to: 2)
    change.told(.max)
    #expect(change.answered(by: Self.start(of: 2, answers: 0)))
    #expect(!change.answered(by: Self.start(of: 2, answers: .max - 1)))
  }

  @Test("a switch none of whose viewports went out is over once its display is the one shown and drawn")
  func overWithNothingGoneOut() {
    let change = DisplaySwitch(to: 1)
    #expect(!change.answered(by: Self.start(of: 1, answers: 9)))
    #expect(!change.isOver(start: Self.start(of: 1, answers: 9), drawn: nil))
    #expect(change.isOver(start: Self.start(of: 1, answers: 9), drawn: 1))
    var told = change
    told.told(10)
    #expect(!told.isOver(start: Self.start(of: 1, answers: 9), drawn: 1))
  }
}
