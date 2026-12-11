import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StagePaneFocusTests {
  private func focus(_ field: Focus.Field, turn: UInt8) -> Focus {
    Focus(window: nil, caret: Region(x: 0, y: 32768, width: 2, height: 2), field: field, turn: turn)
  }

  // A pane whose input controls Studio on `clock`, and has heard where the Mac's focus stands: on what takes no typing.
  private func controlling(on clock: ManualClock) -> StagePane {
    let pane = StagePane(clipboard: MobileClipboard(.empty), choice: { KeyboardChoice() }, clock: clock)
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.input.show(.controlling)
    pane.heard(focus(.notText, turn: 0))
    return pane
  }

  // The focus waited for settles.
  private func settle(_ clock: ManualClock, after wait: Duration) async {
    await eventually { clock.sleeping == 1 }
    clock.advance(by: wait)
    await EchoTestSupport.settle()
  }

  @Test("a new turn into a password field brings the keyboard for a password once it settles, the place at the caret")
  func brought() async throws {
    let clock = ManualClock()
    let pane = controlling(on: clock)
    pane.heard(focus(.secret, turn: 1))
    #expect(pane.input.secret)
    await settle(clock, after: FieldKeyboard.showAfter)
    #expect(pane.input.typing)
    let place = try #require(pane.place)
    #expect(abs(place.y - 0.5) < 0.001)
  }

  @Test("the person's hide holds until focus is newly placed, and counts only while the keyboard was asked for")
  func personsHide() async {
    let clock = ManualClock()
    let pane = controlling(on: clock)
    pane.input.typing = true
    pane.heard(focus(.text, turn: 1))
    pane.input.keyboardHidden()
    await settle(clock, after: FieldKeyboard.showAfter)
    #expect(!pane.input.typing)
    pane.heard(focus(.text, turn: 2))
    pane.input.keyboardHidden()
    await settle(clock, after: FieldKeyboard.showAfter)
    #expect(pane.input.typing)
  }

  @Test("focus wanted again within a session keeps where things stood, so the next turn brings the keyboard")
  func wantedAgain() async {
    let clock = ManualClock()
    let pane = controlling(on: clock)
    pane.input.draw(.studio(.watching))
    pane.input.show(.controlling)
    pane.heard(focus(.text, turn: 1))
    await settle(clock, after: FieldKeyboard.showAfter)
    #expect(pane.input.typing)
  }
}
