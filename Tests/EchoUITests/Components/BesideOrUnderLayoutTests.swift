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
}
