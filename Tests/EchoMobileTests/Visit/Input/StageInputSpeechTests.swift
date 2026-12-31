import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputSpeechTests {
  private func text(_ text: String) throws -> InputMessage {
    .text(try #require(TypedText(text)))
  }

  // Input that has controlled Studio a while, so nothing that went as control began may still be on its way.
  private func settled() -> (StageInput, Recorder<InputMessage>) {
    let clock = ManualClock()
    let made = StageInput.controlling(clock: clock)
    clock.advance(by: .seconds(2))
    return made
  }

  @Test("with ⌘ latched it comes up around what is said, one letter alone too, and only the Return after it takes it")
  func latched() throws {
    let (input, sent) = settled()
    input.tapRow(.command)
    let before = sent.all.count
    input.say("w", returning: false)
    let command = KeyCode.leftCommand
    let around: [InputMessage] = try [.key(command, false), text("w"), .key(command, true, .command)]
    #expect(Array(sent.all.dropFirst(before)) == around)
    #expect(input.row.latches[.command] == .once)
    input.say("5", returning: true)
    let entered = try InputMessage.key(KeyCode.returnKey, true, .command)
    #expect(sent.all.contains(entered))
    #expect(input.row.latches[.command, default: .off] == .off)
  }

  @Test("two things said one after the other stand a space apart, as they follow what was typed")
  func followsTyping() throws {
    let (input, sent) = settled()
    input.type("so")
    input.say("hello", returning: false)
    input.say("world", returning: false)
    #expect(try sent.all == [text("so"), text(" hello"), text(" world")])
  }

  @Test("said over a paused picture, the words and their Return wait, and go in order as it is back")
  func paused() throws {
    let (input, sent) = settled()
    var paused = ViewerChromeState.studio(.controlling)
    paused.mode = .watching
    paused.canControl = false
    paused.controlReturns = true
    paused.dimmed = true
    input.draw(paused)
    let before = sent.all.count
    input.say("ls", returning: true)
    #expect(sent.all.count == before)
    input.draw(.studio(.controlling))
    let entered: [InputMessage] = try [.key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
    #expect(try Array(sent.all.dropFirst(before)) == [text("ls")] + entered)
  }

  @Test("an empty Line gives way, so what is said goes to the Mac and never waits in the strip")
  func emptyLine() throws {
    let (input, sent) = settled()
    input.line = true
    input.say("hello", returning: false)
    #expect(try sent.all == [text("hello")])
    #expect(!input.typed.holds)
  }

  @Test("a tap on another word waiting in the strip selects it, one past them puts the caret at their end")
  func picksAnother() {
    let input = settled().0
    input.fix("two bets on fryday", at: 4..<8)
    input.type("beds")
    input.pickTyped(at: 13)
    #expect(input.typed.selected == 12..<18)
    input.type("Friday")
    input.pickTyped(at: 0)
    input.pickTyped(at: nil)
    input.type("!")
    #expect(input.typed.waiting == "two beds on Friday!")
  }

  @Test("words said and all deleted leave nothing of the kind behind: what is typed next is typed")
  func deletedWhole() throws {
    let (input, sent) = settled()
    input.fix("no", at: 0..<2)
    input.typeDelete()
    #expect(!input.typed.said && !input.typed.holds)
    input.type("a")
    #expect(try sent.all == [text("a")])
  }

  @Test("the on-screen keyboard follows no field on the Mac while the person talks")
  func keyboardStays() {
    let input = settled().0
    input.hardwareKeyboard = false
    #expect(input.followsFields)
    input.talk = TalkUnderWay(end: { _ in }, fixWord: { _ in false })
    #expect(!input.followsFields)
  }

  @Test("a modifier pressed while the person talks comes up on the Mac once the talk is over, and no key goes")
  func modifierAcrossTheTalk() throws {
    let (input, sent) = StageInput.controlling()
    input.talk = TalkUnderWay(end: { _ in }, fixWord: { _ in false })
    #expect(!input.began(.test(0xE3, 1 << 20)))
    #expect(!input.began(.test(0x06, 1 << 20, "c")))
    input.talk = nil
    _ = input.ended(.test(0x06, 1 << 20, "c"))
    _ = input.ended(.test(0xE3))
    let keys = sent.all.compactMap { if case .key(let key) = $0 { key } else { nil } }
    #expect(keys.map(\.down) == [true, false] && Set(keys.map(\.code)).count == 1)
    #expect(keys.last?.modifiers == [])
  }
}
