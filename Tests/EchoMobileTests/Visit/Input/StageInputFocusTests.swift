import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputFocusTests {
  private func focus(_ field: Focus.Field, turn: UInt8) -> Focus {
    Focus(window: nil, caret: Region(x: 0, y: 32768, width: 2, height: 2), field: field, turn: turn)
  }

  // Input controlling Studio on `clock`, telling what it wants of the Mac's focus.
  private func controlling(on clock: ManualClock) -> (StageInput, Recorder<Bool>) {
    let (input, _) = StageInput.kept(clock: clock)
    let wanted = Recorder<Bool>()
    input.events.focusWanted = { wanted.record($0) }
    input.show(.controlling)
    return (input, wanted)
  }

  @Test("the stage wants focus only while controlling and taking the keys, with no hardware keyboard attached")
  func wanted() {
    let (input, wanted) = controlling(on: ManualClock())
    input.hardwareKeyboard = true
    input.hardwareKeyboard = false
    input.draw(.studio(.watching))
    #expect(wanted.all == [true, false, true, false])
  }

  @Test("a new turn into a password field brings the keyboard for a password once it settles, the place at the caret")
  func brought() async {
    let clock = ManualClock()
    let (input, _) = controlling(on: clock)
    let places = Recorder<CGPoint>()
    input.caretPlaced = { places.record($0) }
    input.heard(focus(.notText, turn: 0))
    input.heard(focus(.secret, turn: 1))
    #expect(input.secret)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: FieldKeyboard.showAfter)
    await eventually { input.typing }
    #expect(places.all.count == 1)
  }

  @Test("the person's hide counts only while the keyboard was still asked for")
  func personsHide() {
    let (input, _) = controlling(on: ManualClock())
    input.heard(focus(.notText, turn: 0))
    input.typing = true
    input.heard(focus(.text, turn: 1))
    input.keyboardHidden()
    #expect(input.fieldKeyboard.due(at: .seconds(1), up: false, busy: false) == nil)
    input.heard(focus(.text, turn: 2))
    input.keyboardHidden()
    #expect(input.fieldKeyboard.due(at: .seconds(2), up: false, busy: false) == .show)
  }
}
