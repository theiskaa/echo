import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// The on-screen keyboard's Delete held, as one held Delete on the Mac.
@MainActor
struct StageInputDeleteTests {
  // `UIKeyModifierFlags`' bits, and HID usages, as UIKit gives them.
  private let shift = 1 << 17
  private let option = 1 << 19
  private let leftShift = 0xE1
  private let leftOption = 0xE2
  private let hardwareDelete = 0x2A

  @Test("any other input ends a held Delete with its up first: a character, then a click")
  func otherInputEndsDelete() throws {
    let (input, sent) = StageInput.controlling()
    input.typeDelete()
    input.typeDelete()
    input.type("x")
    let click = try #require(Click(button: Click.primary, down: true, count: 1, x: 1, y: 1))
    input.typeDelete()
    input.send(.click(click))
    #expect(try sent.all == [down, up, down, up, text("x"), down, up, .click(click)])
  }

  @Test("a held Delete comes up once its wait passes with no call, and nothing here repeats it meanwhile")
  func deleteEndsAfterTheWait() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.typeDelete()
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { clock.sleeping == 1 }
    #expect(try sent.all == [down])
    clock.advance(by: DeleteRun.firstWait - KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 2 }
    #expect(try sent.all == [down, up])
  }

  @Test("a held Delete's wait counts from its call, however late the wait itself begins")
  func waitCountsFromTheCall() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.typeDelete()
    clock.advance(by: DeleteRun.firstWait - .milliseconds(1))
    #expect(try sent.all == [down])
    clock.advance(by: .milliseconds(1))
    await eventually { sent.all.count == 2 }
    #expect(try sent.all == [down, up])
  }

  @Test("control stopping ends a held Delete by its let go, and no up of it comes after")
  func letGoEndsDelete() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.typeDelete()
    input.draw(.studio(.watching))
    await eventually { clock.sleeping == 0 }
    clock.advance(by: DeleteRun.firstWait)
    #expect(try sent.all == [down, .letGo(LetGo())])
  }

  @Test("the visit ending with the on-screen keyboard up lets go of a held Delete, with no up of its own after")
  func endWithKeyboardUp() throws {
    let (input, sent) = StageInput.controlling()
    input.toggleKeyboard()
    input.typeDelete()
    input.end()
    #expect(try sent.all == [down, .letGo(LetGo())])
  }

  @Test("the on-screen keyboard going ends a held Delete")
  func keyboardGoingEndsDelete() throws {
    let (input, sent) = StageInput.controlling()
    input.toggleKeyboard()
    input.typeDelete()
    input.keyboardHidden()
    #expect(try sent.all == [down, up])
  }

  @Test("a modifier held once goes with one Delete alone, its whole press; the calls after it are plain Deletes")
  func onceGoesWithOneDelete() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.toggleKeyboard()
    input.tapRow(.option)
    let before = sent.all.count
    input.typeDelete()
    input.typeDelete()
    input.typeDelete()
    input.keyboardHidden()
    #expect(
      try Array(sent.all.dropFirst(before)) == [
        .key(KeyCode.delete, true, .option), .key(KeyCode.delete, false, .option), .key(KeyCode.leftOption, false),
        down, up, down, up,
      ]
    )
  }

  @Test("a hardware modifier let go during a held Delete ends it first, so its one up goes before the modifier's")
  func modifierUpEndsDelete() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftShift, shift))
    input.typeDelete()
    _ = input.ended(.test(leftShift))
    #expect(
      try sent.all == [
        .key(KeyCode.leftShift, true, .shift), .key(KeyCode.delete, true, .shift), .key(KeyCode.delete, false, .shift),
        .key(KeyCode.leftShift, false),
      ]
    )
  }

  @Test("with ⌥Delete the control shortcut, the on-screen Delete never claims it, so a hardware Delete's up still goes")
  func neverBecomesTheShortcut() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.delete, character: "\u{8}", modifiers: .option)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    let toggles = Recorder<Int>()
    var events = StageEvents.none
    events.toggle = { toggles.record(toggles.all.count) }
    input.events = events
    input.show(.controlling)
    _ = input.began(.test(hardwareDelete))
    _ = input.began(.test(leftOption, option))
    input.typeDelete()
    _ = input.ended(.test(hardwareDelete, option))
    #expect(deletes(in: sent) == [true, false, true, false])
    #expect(toggles.all.isEmpty)
  }

  @Test("with ⌥Delete the control shortcut and ⌥ held once, the on-screen Delete goes as ⌥Delete alone, using it up")
  func onceNeverClaimsTheShortcut() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.delete, character: "\u{8}", modifiers: .option)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    input.show(.controlling)
    input.tapRow(.option)
    input.typeDelete()
    #expect(deletes(in: sent) == [true, false])
    #expect(input.row.latches[.option] == .off)
  }

  @Test(
    "the stage's window giving the key to another of its scene's windows lets a key held come up on the Mac, then go"
  )
  func windowResignedKeyLetsUp() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(4))
    input.leaveFront(in: CGSize(width: 400, height: 300))
    #expect(try sent.all == [.key(0x00, true), .key(0x00, false), .letGo(LetGo())])
  }

  @Test("a call while the row's own Delete is down is a fresh press of it, and the row's lift its one up")
  func rowDeleteHeld() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.delete), at: .zero)
    input.typeDelete()
    input.row(.lift(.delete), at: .seconds(1))
    #expect(try sent.all == [down, up, down, up])
  }

  @Test("a call while the row's Delete is held and repeating leaves its repeats going, timed from its own down")
  func rowRepeatGoesOn() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.delete), at: .zero)
    await eventually { clock.sleeping == 1 }
    input.typeDelete()
    // The row's repeat and the call's run wait on the clock.
    await eventually { clock.sleeping == 2 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { sent.all.count == 4 }
    await eventually { clock.sleeping == 2 }
    clock.advance(by: KeyRepeatPace.standard.interval)
    await eventually { sent.all.count == 5 }
    #expect(try sent.all == [down, up, down, down, down])
  }

  @Test("a modifier held once goes with one Delete while the row's Delete is held, and the calls after it go plain")
  func onceWithRowDeleteHeld() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.delete), at: .zero)
    input.tapRow(.option, at: .milliseconds(10))
    input.typeDelete()
    input.typeDelete()
    let downs = sent.all.compactMap { message -> Modifiers? in
      guard case .key(let key) = message, key.code == KeyCode.delete, key.down else {
        return nil
      }
      return key.modifiers
    }
    #expect(downs == [[], .option, []])
  }

  @Test(
    "a call while a hardware Delete is held is a fresh press of it, and the hardware up the last up, also at a let go"
  )
  func hardwareDeleteHeld() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(hardwareDelete))
    input.typeDelete()
    input.typeDelete()
    _ = input.ended(.test(hardwareDelete))
    #expect(deletes(in: sent) == [true, false, true, false, true, false])
    _ = input.began(.test(hardwareDelete))
    input.typeDelete()
    input.letGo()
    #expect(deletes(in: sent) == [true, false, true, false, true, false, true, false, true])
  }

  @Test(
    "a held Delete's later calls, and a call while the row's Delete is down, go as fresh presses, never as repeats"
  )
  func laterCallsArePresses() throws {
    let clipboard = MobileClipboard(.empty)
    let input = StageInput(clipboard: clipboard, choice: { KeyboardChoice() }, clock: ManualClock())
    let sent = Recorder<InputMessage>()
    let repeats = Recorder<Key>()
    let visit = VisitInput(
      clipboard: clipboard.reader(),
      sendRepeat: { repeats.record($0) },
      send: { sent.record($0) }
    )
    input.begin(visit)
    input.show(.controlling)
    input.typeDelete()
    input.typeDelete()
    input.typeDelete()
    input.row(.press(.delete), at: .zero)
    input.typeDelete()
    input.draw(.studio(.watching))
    #expect(repeats.all.isEmpty)
    #expect(try sent.all == [down, up, down, up, down, up, down, up, down, .letGo(LetGo())])
  }

  @Test("a whole word the keyboard takes while its Delete is held goes as one more Delete of the run, never a fix")
  func wordWhileHeldIsOneMore() throws {
    let (input, sent) = StageInput.controlling()
    input.type("hello world")
    input.typeDelete()
    input.typeReplacing(6..<10, with: "")
    #expect(try sent.all == [text("hello world"), down, up, down])
  }

  @Test("held 2 s past all typed here, the keyboard's Delete goes one press a call and one up after the last")
  func heldTwoSecondsPastTheTail() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.type("hi")
    let before = sent.all.count
    // The keyboard's own pace, as measured: the first call as the finger lands, the next after 500 ms, then one every
    // 100 ms until it lifts at 2 s.
    input.typeDelete()
    clock.advance(by: .milliseconds(500))
    for call in 0..<15 {
      if call > 0 {
        clock.advance(by: .milliseconds(100))
      }
      input.typeDelete()
    }
    #expect(input.keyboardStart < input.buffer.length)
    let held = Array(sent.all.dropFirst(before))
    let presses = Array(repeating: [try up, try down], count: 15)
      .flatMap(\.self)
    #expect(try held == [down] + presses)
    await eventually { clock.sleeping == 1 }
    clock.advance(by: DeleteRun.wait)
    await eventually { sent.all.count == before + held.count + 1 }
    // Nothing waits to go after it.
    await eventually { clock.sleeping == 0 }
    #expect(try Array(sent.all.dropFirst(before + held.count)) == [up])
  }

  @Test("the row's Delete held 2 s goes down once, repeats at the Mac's pace, and comes up once at the lift")
  func rowDeleteHeldTwoSeconds() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    let pace = KeyRepeatPace.standard
    input.row(.press(.delete), at: .zero)
    var repeats = 0
    var held = pace.delay
    while held <= .seconds(2) {
      await eventually { clock.sleeping == 1 }
      clock.advance(by: repeats == 0 ? pace.delay : pace.interval)
      repeats += 1
      await eventually { sent.all.count == 1 + repeats }
      held += pace.interval
    }
    input.row(.lift(.delete), at: .seconds(2))
    // Nothing waits to repeat after the lift.
    await eventually { clock.sleeping == 0 }
    #expect(try sent.all == [down] + Array(repeating: try down, count: repeats) + [up])
  }

  @Test("a Delete that takes the last of the text waiting here stops a held Delete there; a new press goes on")
  func heldDeleteStopsAtTheDraftsStart() throws {
    let (input, sent) = StageInput.controlling()
    input.dictating(true)
    input.type("ab")
    input.dictating(false)
    input.typeDelete()
    #expect(input.keyboardStart == -1)
    input.typeDelete()
    #expect(input.keyboardStart == .zero)
    #expect(sent.all.isEmpty)
    input.typeDelete()
    #expect(input.keyboardStart == -1)
    #expect(try sent.all == [down])
  }

  @Test("the keyboard's text starts before the text here only while its Delete goes to the Mac")
  func keyboardStartsBeforeOnlyForTheMac() {
    let (input, _) = StageInput.controlling()
    #expect(input.keyboardStart == -1)
    input.secret = true
    input.line = true
    #expect(input.keyboardStart == -1)
    input.secret = false
    #expect(input.keyboardStart == .zero)
    input.line = false
    input.show(.watching)
    #expect(input.keyboardStart == .zero)
  }

  private func deletes(in sent: Recorder<InputMessage>) -> [Bool] {
    sent.all.compactMap { message -> Bool? in
      guard case .key(let key) = message, key.code == KeyCode.delete else {
        return nil
      }
      return key.down
    }
  }

  private var down: InputMessage {
    get throws { try .key(KeyCode.delete, true) }
  }

  private var up: InputMessage {
    get throws { try .key(KeyCode.delete, false) }
  }

  private func text(_ text: String) throws -> InputMessage {
    .text(try #require(TypedText(text)))
  }
}
