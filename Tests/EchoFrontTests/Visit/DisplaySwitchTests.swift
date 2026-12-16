import Testing

@testable import EchoFront

/// A display switch, until a start answers it.
struct DisplaySwitchTests {
  @Test("a switch whose viewport went out is answered only by a later start, and is over once that is of its display")
  func answeredByLaterStart() {
    var change = DisplaySwitch(to: 2)
    change.told(after: 3)
    #expect(!change.answered(by: 3))
    #expect(change.answered(by: 4))
    #expect(!change.isOver(starts: 4, started: 1, drawn: 1))
    #expect(change.isOver(starts: 4, started: 2, drawn: nil))
  }

  @Test("a switch none of whose viewports went out is over once its display is the one shown and drawn")
  func overWithNothingGoneOut() {
    let change = DisplaySwitch(to: 1)
    #expect(!change.answered(by: 9))
    #expect(!change.isOver(starts: 9, started: 1, drawn: nil))
    #expect(change.isOver(starts: 9, started: 1, drawn: 1))
    var told = change
    told.told(after: 9)
    #expect(!told.isOver(starts: 9, started: 1, drawn: 1))
  }
}
