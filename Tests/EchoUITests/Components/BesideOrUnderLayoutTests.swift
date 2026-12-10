import Testing

@testable import EchoUI

struct BesideOrUnderLayoutTests {
  @Test("a control stands beside its words only where both fit whole on one line with the room between them")
  func fitsBeside() {
    #expect(BesideOrUnderLayout.fitsBeside(words: 100, control: 40, gap: 10, in: 150))
    #expect(BesideOrUnderLayout.fitsBeside(words: 100, control: 40, gap: 10, in: 400))
    #expect(!BesideOrUnderLayout.fitsBeside(words: 100, control: 40, gap: 10, in: 149))
    #expect(!BesideOrUnderLayout.fitsBeside(words: 300, control: 40, gap: 10, in: 320))
  }

  @Test("a control wider than the row, under the words, has the row's width and never widens it")
  func widthUnder() {
    #expect(BesideOrUnderLayout.widthUnder(control: 400, indent: 0, in: 300) == 300)
    #expect(BesideOrUnderLayout.widthUnder(control: 400, indent: 16, in: 300) == 284)
    #expect(BesideOrUnderLayout.widthUnder(control: 400, indent: -16, in: 300) == 316)
    #expect(BesideOrUnderLayout.widthUnder(control: 120, indent: 16, in: 300) == 120)
  }
}
