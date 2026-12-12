import EchoFront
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

  @Test("any other input ends a held Delete with its up first: a character, then a click")
  func otherInputEndsDelete() throws {
    let (input, sent) = StageInput.controlling()
    input.typeDelete()
    input.typeDelete()
    input.type("x")
    let click = try #require(Click(button: Click.primary, down: true, count: 1, x: 1, y: 1))
    input.typeDelete()
    input.send(.click(click))
    #expect(try sent.all == [down, down, up, text("x"), down, up, .click(click)])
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

  @Test("a let go ends a held Delete, and no up of it comes after")
  func letGoEndsDelete() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.typeDelete()
    input.letGo()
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

  @Test("a modifier held once goes with one Delete alone, its whole press; the calls after it are a plain held Delete")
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
        down, down, up,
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

  @Test("with ⌥Delete the control shortcut, a held Delete never becomes it: its one down still gets its one up")
  func neverBecomesTheShortcut() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.delete, character: "\u{8}", modifiers: .option)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    input.show(.controlling)
    _ = input.began(.test(leftShift, shift))
    _ = input.began(.test(leftOption, shift | option))
    input.typeDelete()
    _ = input.ended(.test(leftShift, option))
    input.typeDelete()
    let deletes = sent.all.compactMap { message -> Bool? in
      guard case .key(let key) = message, key.code == KeyCode.delete else {
        return nil
      }
      return key.down
    }
    #expect(deletes == [true, false])
  }

  @Test("the stage's window giving the key to another of its scene's windows lets a key held come up on the Mac")
  func windowResignedKeyLetsUp() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(4))
    input.windowResignedKey()
    #expect(try sent.all == [.key(0x00, true), .key(0x00, false)])
  }

  @Test("a call while the row's own Delete is down is one more down, and the row's lift its one up")
  func rowDeleteHeld() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.delete), at: .zero)
    input.typeDelete()
    input.row(.lift(.delete), at: .seconds(1))
    #expect(try sent.all == [down, down, up])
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
