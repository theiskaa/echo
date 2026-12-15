import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// One key pressed from more than one place, the hardware keyboard, the keys row and the on-screen keyboard, and the
/// remaps in front of them.
@MainActor
struct StageInputOverlapTests {
  // `UIKeyModifierFlags`' bit for ⌥, and HID usages, as UIKit gives them.
  private let option = 1 << 19
  private let leftOption = 0xE2
  private let hardwareDelete = 0x2A
  private let space = 0x2C
  private let q = 0x14
  private let v = 0x19

  @Test("a shortcut the row gave control back with holds nothing once control is taken again, so it gives it back")
  func rowShortcutForgottenAtStop() throws {
    let shortcut = ControlShortcut(keyCode: KeyCode.delete, character: "\u{8}", modifiers: .option)
    let (input, sent) = StageInput.kept(choice: KeyboardChoice(shortcut: shortcut))
    let toggles = Recorder<Int>()
    var events = StageEvents.none
    events.toggle = { toggles.record(toggles.all.count) }
    input.events = events
    input.show(.controlling)
    input.tapRow(.option)
    input.row(.press(.delete), at: .seconds(1))
    input.show(.watching)
    input.show(.controlling)
    input.tapRow(.option, at: .seconds(2))
    _ = input.began(.test(hardwareDelete))
    #expect(toggles.all.count == 2)
    #expect(deletes(in: sent).isEmpty)
  }

  @Test("the on-screen Delete, the newest key, stops a key of the row repeating")
  func screenDeleteStopsOtherRepeat() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    input.row(.press(.forwardDelete), at: .zero)
    await eventually { clock.sleeping == 1 }
    input.typeDelete()
    await settle(turns: 100)
    clock.advance(by: .seconds(1))
    await settle(turns: 100)
    let downs = sent.all.compactMap { message -> UInt16? in
      guard case .key(let key) = message, key.down else {
        return nil
      }
      return key.code
    }
    #expect(downs == [KeyCode.forwardDelete, KeyCode.delete])
  }

  @Test("a ⌥Space remapped with no ⌥ press seen leaves no ⌘ held once the keys stop being followed")
  func remapReleased() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(space, option))
    _ = input.ended(.test(space, option))
    input.windowResignedKey(in: CGSize(width: 400, height: 300))
    _ = input.began(.test(q))
    let keys = sent.all.compactMap { message -> Key? in
      guard case .key(let key) = message else {
        return nil
      }
      return key
    }
    #expect(keys.contains { $0.code == KeyCode.leftCommand && !$0.down })
    #expect(keys.last?.modifiers == [])
  }

  @Test("V held with ⌥ after ⌥Space goes as one ⌘V and never repeats as raw ⌘Vs")
  func remappedPasteNeverRepeats() async throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.controlling(clock: clock)
    _ = input.began(.test(leftOption, option))
    _ = input.began(.test(space, option))
    _ = input.ended(.test(space, option))
    _ = input.began(.test(v, option, "v"))
    guard case .key(let last) = sent.all.last else {
      Issue.record("no key went")
      return
    }
    #expect(last.code == 0x09 && last.down && last.modifiers == .command)
    await settle(turns: 100)
    #expect(clock.sleeping == 0)
  }

  @Test("a quick ⌥ touch during an on-screen call while the row's Delete is held goes with that call alone")
  func quickOptionTouchIsAHold() throws {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.delete), at: .zero)
    input.row(.press(.option), at: .seconds(1))
    input.typeDelete()
    input.row(.lift(.option), at: .seconds(1) + .milliseconds(10))
    input.typeDelete()
    let downs = sent.all.compactMap { message -> Modifiers? in
      guard case .key(let key) = message, key.code == KeyCode.delete, key.down else {
        return nil
      }
      return key.modifiers
    }
    #expect(downs == [[], .option, []])
    #expect(input.row.latches[.option] == .off)
  }

  @Test("Delete held on the hardware keyboard and the row is one press: one down, and its up as the last lets go")
  func hardwareAndRowDeleteOnePress() throws {
    let (input, sent) = StageInput.controlling()
    _ = input.began(.test(hardwareDelete))
    input.row(.press(.delete), at: .zero)
    _ = input.ended(.test(hardwareDelete))
    #expect(deletes(in: sent) == [true])
    input.row(.lift(.delete), at: .seconds(1))
    #expect(deletes(in: sent) == [true, false])
  }

  private func deletes(in sent: Recorder<InputMessage>) -> [Bool] {
    sent.all.compactMap { message -> Bool? in
      guard case .key(let key) = message, key.code == KeyCode.delete else {
        return nil
      }
      return key.down
    }
  }
}
