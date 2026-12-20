import EchoWire
import Testing

@testable import EchoViewer

struct KeepAskTests {
  private static func reply(sent: UInt64) -> ClockReply {
    ClockReply(answering: ClockProbe(id: 1, sent: sent), received: sent + 1, replied: sent + 2)
  }

  @Test("only an iPhone or iPad asks whether the Mac keeps sent files, never a Mac")
  func isAsked() {
    #expect(ViewerKind.allCases.map(KeepAsk.isAsked) == [false, true, true])
  }

  @Test("an answer to the ask says the Mac keeps sent files, and nothing after changes it")
  func answered() {
    var ask = KeepAsk()
    #expect(ask.asks(true))
    ask.sent(at: 100)
    #expect(!ask.asks(true))
    #expect(ask.spoke() == nil)
    #expect(ask.answered() == true)
    #expect(ask.replied(Self.reply(sent: 200)) == nil)
  }

  @Test("a reply to a probe sent after the ask, with no answer before it, says the Mac doesn't keep them")
  func unanswered() {
    var ask = KeepAsk()
    ask.sent(at: 100)
    #expect(ask.replied(Self.reply(sent: 99)) == nil)
    #expect(ask.replied(Self.reply(sent: 100)) == false)
    #expect(ask.answered() == nil)
  }

  @Test("a session that never asked by the Mac's first word knows it keeps nothing, and takes no answer")
  func neverAsked() {
    var ask = KeepAsk()
    #expect(!ask.asks(false))
    #expect(ask.answered() == nil)
    #expect(ask.spoke() == false)
    #expect(!ask.asks(true))
  }
}
