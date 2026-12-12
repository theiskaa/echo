import EchoWire
import Testing

@testable import EchoViewer

struct TailnetAskTests {
  private func mac(_ name: String, _ last: UInt8) throws -> TailnetMac {
    let route = try #require(TailnetRoute(.ipv4, bytes: [100, 64, 0, last]))
    return try #require(TailnetMac(name: name, route: route))
  }

  @Test("an answer is taken only after the ask, and only the first")
  func onlyFirstAfterAsk() throws {
    var ask = TailnetAsk()
    let macs = TailnetMacs(firstOf: [try mac("studio", 2)])
    #expect(ask.answer(macs, kept: []) == nil)
    ask.sent()
    #expect(ask.answer(macs, kept: []) == macs.list)
    #expect(ask.answer(macs, kept: []) == nil)
  }

  @Test("a Mac at one of the shared Mac's own addresses, said this session or kept, is left out")
  func neverItself() throws {
    var ask = TailnetAsk()
    let said = try mac("again", 1)
    let kept = try mac("other-name", 3)
    let studio = try mac("studio", 2)
    ask.heard(Routes(firstOf: [said.route]))
    ask.sent()
    let list = ask.answer(TailnetMacs(firstOf: [said, studio, kept]), kept: [kept.route])
    #expect(list == [studio])
  }
}
