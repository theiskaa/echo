import CoreGraphics
import EchoFront
import EchoTestClock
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

  // A pane whose input controls Studio on `clock` with a hardware keyboard attached, zoomed past Fit.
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
    return pane
  }

  // The caret at `x` across the display, as the Mac tells it.
  private func caret(at x: UInt16) -> Focus {
    Focus(window: nil, caret: Region(x: x, y: 32768, width: 2, height: 2), field: .text, turn: 0)
  }

  // Where the view is asked to follow a caret the Mac told, as shares of the display.
  private static func followed(_ focus: Focus) -> CGRect? {
    focus.caret.map { caret in
      CGRect(
        x: Pointer.share(caret.x),
        y: Pointer.share(caret.y),
        width: Pointer.share(caret.width),
        height: Pointer.share(caret.height)
      )
    }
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
    let carets = [caret(at: 0), caret(at: 200)]
    _ = pane.input.began(.test(0x04, 0, "a"))
    pane.heard(carets[0])
    _ = pane.input.began(.test(0x05, 0, "b"))
    pane.heard(carets[1])
    #expect(followed.all == carets.compactMap(Self.followed))
    pane.zoomed(to: .fit, middle: StagePane.centre)
    #expect(!pane.input.focusWanted)
  }

  @Test("once the person moves the view, only a key typed brings caret following back, never a modifier pressed")
  func modifierKeepsThePause() {
    let pane = typingOnHardware(on: ManualClock())
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    _ = pane.input.began(.test(0x04, 0, "a"))
    _ = pane.input.ended(.test(0x04, 0, "a"))
    pane.movedByHand(to: nil)
    _ = pane.input.began(.test(0xE1, 0x2_0000))
    _ = pane.input.ended(.test(0xE1))
    pane.heard(caret(at: 100))
    #expect(followed.all.isEmpty)
    _ = pane.input.began(.test(0x05, 0, "b"))
    pane.heard(caret(at: 200))
    #expect(followed.all == [caret(at: 200)].compactMap(Self.followed))
  }

  @Test("a copy with ⌘ after the person moved the view keeps the pause, and the next letter typed ends it")
  func copyKeepsThePause() {
    let pane = typingOnHardware(on: ManualClock())
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    _ = pane.input.began(.test(0x04, 0, "a"))
    _ = pane.input.ended(.test(0x04, 0, "a"))
    pane.movedByHand(to: nil)
    _ = pane.input.began(.test(0xE3, 0x10_0000))
    _ = pane.input.began(.test(0x06, 0x10_0000, "c"))
    _ = pane.input.ended(.test(0x06, 0x10_0000, "c"))
    _ = pane.input.ended(.test(0xE3))
    pane.heard(caret(at: 100))
    #expect(followed.all.isEmpty)
    _ = pane.input.began(.test(0x05, 0, "b"))
    pane.heard(caret(at: 200))
    #expect(followed.all == [caret(at: 200)].compactMap(Self.followed))
  }

  @Test("a floating keyboard moving while the caret is followed has it looked at again, and not after a move by hand")
  func floatingKeyboardRechecks() throws {
    let pane = typingOnHardware(on: ManualClock())
    let followed = Recorder<CGRect>()
    pane.stage.followCaret = { followed.record($0) }
    _ = pane.input.began(.test(0x04, 0, "a"))
    pane.heard(caret(at: 100))
    let floating = CGRect(x: 100, y: 200, width: 320, height: 260)
    pane.keyboard(floatsOver: floating)
    pane.keyboard(floatsOver: floating)
    pane.keyboard(floatsOver: floating.offsetBy(dx: 0, dy: 40))
    let once = try #require(Self.followed(caret(at: 100)))
    #expect(followed.all == Array(repeating: once, count: 3))
    pane.movedByHand(to: nil)
    pane.keyboard(floatsOver: floating)
    pane.keyboard(floatsOver: nil)
    #expect(followed.all.count == 3)
    #expect(pane.floating == nil)
  }

  @Test("focus never brings the on-screen keyboard while a hardware keyboard is attached, nor a show it waited for")
  func hardwareKeyboardKeepsTheKeyboard() async {
    let clock = ManualClock()
    let attached = typingOnHardware(on: clock)
    attached.heard(focus(.notText, turn: 0))
    attached.heard(focus(.text, turn: 1))
    await EchoTestSupport.settle()
    #expect(clock.sleeping == 0)
    let attaching = controlling(on: clock)
    attaching.zoomed(to: .zoomed(1.5), middle: StagePane.centre)
    attaching.heard(focus(.text, turn: 1))
    attaching.input.hardwareKeyboard = true
    await settle(clock, after: FieldKeyboard.showAfter)
    #expect(!attaching.input.typing)
  }

  @Test("a field heard with a hardware keyboard stands once it is detached: a password stays one, the next brings it")
  func detached() async {
    let clock = ManualClock()
    let pane = typingOnHardware(on: clock)
    pane.heard(focus(.secret, turn: 4))
    #expect(pane.input.secret)
    #expect(!pane.input.typing)
    pane.input.hardwareKeyboard = false
    #expect(pane.input.secret)
    pane.heard(focus(.text, turn: 5))
    await settle(clock, after: FieldKeyboard.showAfter)
    #expect(pane.input.typing)
  }
}
