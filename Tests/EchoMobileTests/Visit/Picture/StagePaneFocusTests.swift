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

  // A pane whose input controls Studio on `clock` with a hardware keyboard attached, zoomed past Fit, and has heard
  // where the Mac's focus stands.
  private func typingOnHardware(on clock: ManualClock) -> StagePane {
    let pane = StagePane(
      clipboard: MobileClipboard(.empty),
      choice: { KeyboardChoice() },
      clock: clock,
      hardwareKeyboard: true
    )
    pane.begin(VisitInput(clipboard: .empty, send: { _ in }))
    pane.input.show(.controlling)
    pane.zoomed(to: .zoomed(1.5), middle: StagePane.centre)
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

  @Test("with a hardware keyboard a zoomed view follows a caret typed along one field, and at Fit asks for no focus")
  func hardwareKeyboardFollowsTheCaret() {
    let pane = typingOnHardware(on: ManualClock())
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    #expect(pane.input.focusWanted)
    _ = pane.input.began(.test(0x04, 0, "a"))
    pane.heard(Focus(window: nil, caret: Region(x: 0, y: 32768, width: 2, height: 2), field: .text, turn: 0))
    _ = pane.input.began(.test(0x05, 0, "b"))
    pane.heard(Focus(window: nil, caret: Region(x: 200, y: 32768, width: 2, height: 2), field: .text, turn: 0))
    #expect(followed.all.count == 2)
    pane.zoomed(to: .fit, middle: StagePane.centre)
    #expect(!pane.input.focusWanted)
  }

  @Test("focus never brings or changes the on-screen keyboard while a hardware keyboard is attached")
  func hardwareKeyboardKeepsTheKeyboard() async {
    let attached = typingOnHardware(on: ManualClock())
    attached.heard(focus(.secret, turn: 1))
    #expect(!attached.input.secret)
    let clock = ManualClock()
    let attaching = controlling(on: clock)
    attaching.zoomed(to: .zoomed(1.5), middle: StagePane.centre)
    attaching.heard(focus(.text, turn: 1))
    attaching.input.hardwareKeyboard = true
    await settle(clock, after: FieldKeyboard.showAfter)
    #expect(!attaching.input.typing)
  }
}
