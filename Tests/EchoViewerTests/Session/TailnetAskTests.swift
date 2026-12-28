import EchoTestSupport
import EchoWire
import Testing

@testable import EchoViewer

struct TailnetAskTests {
  @Test("the ask goes once, and an answer is taken only after it and the shared Mac's routes, and only the first")
  func onlyFirstAfterAsk() throws {
    var ask = TailnetAsk()
    let macs = TailnetMacs(firstOf: [try .sample("studio", 2)])
    #expect(ask.answer(macs) == nil)
    let first = ask.ask()
    let again = ask.ask()
    #expect(first && !again)
    #expect(ask.answer(macs) == nil)
    ask.heard(Routes(firstOf: [try TailnetMac.sample("work", 1).route]))
    #expect(ask.answer(macs) == macs.list)
    #expect(ask.answer(macs) == nil)
    let afterAnswer = ask.ask()
    #expect(!afterAnswer)
  }

  @Test("an answer after the shared Mac's routes but before the ask is not taken")
  func notBeforeAsk() throws {
    var ask = TailnetAsk()
    let macs = TailnetMacs(firstOf: [try .sample("studio", 2)])
    ask.heard(Routes(firstOf: [try TailnetMac.sample("work", 1).route]))
    #expect(ask.answer(macs) == nil)
  }

  @Test("a Mac at one of the shared Mac's own addresses, as it last said them, is left out")
  func neverItself() throws {
    var ask = TailnetAsk()
    let before = try TailnetMac.sample("before", 3)
    let again = try TailnetMac.sample("again", 1)
    let studio = try TailnetMac.sample("studio", 2)
    ask.heard(Routes(firstOf: [before.route]))
    ask.heard(Routes(firstOf: [again.route]))
    _ = ask.ask()
    #expect(ask.answer(TailnetMacs(firstOf: [again, studio, before])) == [studio, before])
  }
}
