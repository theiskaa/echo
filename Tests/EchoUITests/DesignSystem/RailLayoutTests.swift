import Testing

@testable import EchoUI

struct RailLayoutTests {
  @Test("the keys' tip ends over the files card's place at the picture's foot, and with the keys while it is elsewhere")
  func tipRaise() {
    #expect(RailLayout.tipRaise(card: 368, files: 316) == 52)
    #expect(RailLayout.tipRaise(card: 200, files: 316) == 0)
    #expect(RailLayout.tipRaise(card: 368, files: nil) == 0)
  }

  @Test("the keys' tip is never wider than its card spreads, so the card stands by the keys on a large iPhone too")
  func tipAsWideAsItsCard() {
    #expect(RailLayout.tipWidth(panel: 900, key: KeyRowLayout.key * 2) == NoteCardLayout.width)
  }
}
