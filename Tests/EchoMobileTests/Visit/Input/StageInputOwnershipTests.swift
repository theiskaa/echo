import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// What holds each key down on the Mac, modifiers among them, so every key that went down there comes up once.
@MainActor
struct StageInputOwnershipTests {
  // `UIKeyModifierFlags`' bits, and HID usages, as UIKit gives them.
  private let capsLock = 1 << 16
  private let shift = 1 << 17
  private let option = 1 << 19
  private let hardwareCapsLock = 0x39
  private let leftShift = 0xE1
  private let leftOption = 0xE2
  private let hardwareDelete = 0x2A
  private let hardwareReturn = 0x28
  private let q = 0x14
  private let command = 1 << 20
  private let a = 0x04
  private let tab = 0x2B
  private let leftCommand = 0xE3

  @Test("an on-screen Return with ⌘ held once goes as ⌘Return, never the control shortcut, and ⌘ comes up after it")
  func onScreenReturnNeverTheShortcut() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.returnKey, character: "\r", modifiers: .command)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    let toggles = Recorder<Int>()
    input.events.toggle = { toggles.record(toggles.all.count) }
    input.show(.controlling)
    input.tapRow(.command)
    input.type("\n")
    _ = input.began(.test(q))
    #expect(toggles.all.isEmpty)
    #expect(
      keys(in: sent) == [
        Key(code: KeyCode.leftCommand, down: true, modifiers: .command),
        Key(code: KeyCode.returnKey, down: true, modifiers: .command),
        Key(code: KeyCode.returnKey, down: false, modifiers: .command),
        Key(code: KeyCode.leftCommand, down: false, modifiers: []),
        Key(code: 0x0C, down: true, modifiers: []),
      ]
    )
  }

  @Test("the row's Spotlight as the control shortcut gives control back, and its ⌘ still comes up on the Mac")
  func toggleStillLetsGo() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.space, character: " ", modifiers: .command)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    let toggles = Recorder<Int>()
    input.events.toggle = { toggles.record(toggles.all.count) }
    input.show(.controlling)
    input.row(.press(.spotlight), at: .zero)
    #expect(toggles.all.count == 1)
    #expect(
      keys(in: sent) == [
        Key(code: KeyCode.leftCommand, down: true, modifiers: .command),
        Key(code: KeyCode.leftCommand, down: false, modifiers: []),
      ]
    )
  }

  @Test("a key held while watching is no press of the shortcut's once control is taken, so the row's shortcut toggles")
  func watchingPressForgottenAtStart() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.delete, character: "\u{8}", modifiers: .option)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    let toggles = Recorder<Int>()
    input.events.toggle = { toggles.record(toggles.all.count) }
    input.show(.watching)
    _ = input.began(.test(hardwareDelete))
    input.show(.controlling)
    input.tapRow(.option)
    input.row(.press(.delete), at: .seconds(1))
    #expect(toggles.all.count == 1)
    #expect(deletes(in: sent).isEmpty)
  }

  @Test(
    "text typed on screen stops the row's Delete repeating, and a fix lets go of it first, its lift sending nothing"
  )
  func textStopsRowDelete() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.delete), at: .zero)
    await eventually { clock.sleeping == 1 }
    input.type("a")
    clock.advance(by: KeyRepeatPace.standard.delay + KeyRepeatPace.standard.interval * 3)
    await settle(turns: 100)
    #expect(deletes(in: sent) == [true])
    input.typeReplacing(0..<1, with: "b")
    input.row(.lift(.delete), at: .seconds(1))
    #expect(deletes(in: sent) == [true, false, true, false])
  }

  @Test("hardware Return let go while the row's Return holds it stops its repeats, as the row's never repeats")
  func repeatsOnlyWhileARepeatingHolderHolds() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    _ = input.began(.test(hardwareReturn))
    input.row(.press(.returnKey), at: .zero)
    _ = input.ended(.test(hardwareReturn))
    clock.advance(by: KeyRepeatPace.standard.delay + KeyRepeatPace.standard.interval * 3)
    await settle(turns: 100)
    #expect(returns(in: sent) == [true])
    input.row(.lift(.returnKey), at: .seconds(1))
    #expect(returns(in: sent) == [true, false])
  }

  @Test("hardware Return pressed while the row's Return holds it repeats, as the hardware's does")
  func laterRepeatingHolderRepeats() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.returnKey), at: .zero)
    _ = input.began(.test(hardwareReturn))
    await eventually { clock.sleeping == 1 }
    clock.advance(by: KeyRepeatPace.standard.delay)
    await eventually { returns(in: sent).count == 2 }
    #expect(returns(in: sent) == [true, true])
  }

  @Test("the row's Delete and a row shortcut on Delete held together are one press, its up going as the last lets go")
  func twoRowKeysOnePress() throws {
    let word = RowShortcut(id: "w", name: "", modifiers: .option, key: .delete)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcuts: [word]))
    input.show(.controlling)
    input.row(.press(.delete), at: .zero)
    input.row(.press(.shortcut("w")), at: .milliseconds(10))
    input.row(.lift(.shortcut("w")), at: .milliseconds(20))
    #expect(deletes(in: sent) == [true])
    input.row(.lift(.delete), at: .milliseconds(30))
    #expect(deletes(in: sent) == [true, false])
  }

  @Test(
    "Shift held on the hardware and the row is one press, and its one up at a let go is the last, as is Caps Lock's"
  )
  func modifiersHeldOnce() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftShift, shift))
    input.tapRow(.shift)
    _ = input.began(.test(hardwareCapsLock, shift | capsLock))
    input.windowResignedKey(in: CGSize(width: 400, height: 300))
    _ = input.ended(.test(leftShift))
    #expect(presses(of: KeyCode.leftShift, in: sent) == [true, false])
    #expect(presses(of: KeyCode.capsLock, in: sent) == [true, false])
  }

  @Test("⌘ pressed while ⌥ holds the Mac's switcher stays down there after ⌥ lets go, and comes up with its own up")
  func commandOutlivesRemap() {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(leftOption, option))
    _ = input.began(.test(tab, option, "\t"))
    _ = input.ended(.test(tab, option, "\t"))
    _ = input.began(.test(leftCommand, option | command))
    _ = input.ended(.test(leftOption, command))
    #expect(presses(of: KeyCode.leftCommand, in: sent) == [true])
    _ = input.began(.test(a, command, "a"))
    _ = input.ended(.test(a, command, "a"))
    _ = input.ended(.test(leftCommand))
    #expect(presses(of: KeyCode.leftCommand, in: sent) == [true, false])
    #expect(keys(in: sent).last??.modifiers == [])
  }

  @Test("a hardware keyboard going lets each key it held up on the Mac once, and the row's latch stays")
  func keyboardGoes() {
    let (input, sent) = StageInput.controlling()
    input.tapRow(.command)
    _ = input.began(.test(leftShift, shift))
    _ = input.began(.test(a, shift, "a"))
    input.hardwareKeyboard = false
    #expect(presses(of: KeyCode.leftShift, in: sent) == [true, false])
    #expect(presses(of: 0x00, in: sent) == [true, false])
    #expect(keys(in: sent).last??.modifiers == .command)
    #expect(input.row.latches[.command] == .once)
    let count = sent.all.count
    _ = input.ended(.test(a, shift, "a"))
    _ = input.ended(.test(leftShift))
    #expect(sent.all.count == count)
  }

  @Test("a row key that went into the line and lost its touch to a resign comes up on the Mac when it is pressed there")
  func lineRowKeyForgotten() {
    let (input, sent) = StageInput.controlling()
    input.lineKept = { true }
    input.toggleKeyboard()
    input.type("a")
    input.row(.press(.delete), at: .zero)
    input.windowResignedKey(in: CGSize(width: 400, height: 300))
    input.line = false
    input.row(.press(.delete), at: .seconds(1))
    input.row(.lift(.delete), at: .seconds(1) + .milliseconds(100))
    #expect(deletes(in: sent) == [true, false])
  }

  private func keys(in sent: Recorder<InputMessage>) -> [Key?] {
    sent.all.compactMap { message -> Key? in
      guard case .key(let key) = message else {
        return nil
      }
      return key
    }
  }

  private func presses(of code: UInt16, in sent: Recorder<InputMessage>) -> [Bool] {
    sent.all.compactMap { message -> Bool? in
      guard case .key(let key) = message, key.code == code else {
        return nil
      }
      return key.down
    }
  }

  private func deletes(in sent: Recorder<InputMessage>) -> [Bool] {
    presses(of: KeyCode.delete, in: sent)
  }

  private func returns(in sent: Recorder<InputMessage>) -> [Bool] {
    presses(of: KeyCode.returnKey, in: sent)
  }
}
