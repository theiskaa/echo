import EchoWire
import Testing

@testable import EchoViewer

struct TailnetAskTests {
  private func mac(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
  }

  @Test("the ask goes once, and an answer is taken only after it and the shared Mac's routes, and only the first")
  func onlyFirstAfterAsk() throws {
    var ask = TailnetAsk()
    let macs = TailnetMacs(firstOf: [try mac("studio", 2)])
    #expect(ask.answer(macs) == nil)
    let first = ask.ask()
    let again = ask.ask()
    #expect(first && !again)
    #expect(ask.answer(macs) == nil)
    ask.heard(Routes(firstOf: [try mac("work", 1).route]))
    #expect(ask.answer(macs) == macs.list)
    #expect(ask.answer(macs) == nil)
    let afterAnswer = ask.ask()
    #expect(!afterAnswer)
  }

  @Test("an answer after the shared Mac's routes but before the ask is not taken")
  func notBeforeAsk() throws {
    var ask = TailnetAsk()
    let macs = TailnetMacs(firstOf: [try mac("studio", 2)])
    ask.heard(Routes(firstOf: [try mac("work", 1).route]))
    #expect(ask.answer(macs) == nil)
  }

  @Test("a Mac at one of the shared Mac's own addresses, as it last said them, is left out")
  func neverItself() throws {
    var ask = TailnetAsk()
    let before = try mac("before", 3)
    let again = try mac("again", 1)
    let studio = try mac("studio", 2)
    ask.heard(Routes(firstOf: [before.route]))
    ask.heard(Routes(firstOf: [again.route]))
    _ = ask.ask()
    #expect(ask.answer(TailnetMacs(firstOf: [again, studio, before])) == [studio, before])
  }
}
