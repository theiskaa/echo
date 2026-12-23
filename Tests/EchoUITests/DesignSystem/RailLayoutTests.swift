import Testing

@testable import EchoUI

struct RailLayoutTests {
  @Test("the keys' tip ends over the files card's place beside a card that fills the rail, and with a card of few keys")
  func tipRaise() {
    #expect(RailLayout.tipRaise(card: 368, files: 316) == 52)
    #expect(RailLayout.tipRaise(card: 200, files: 316) == 0)
  }
}
