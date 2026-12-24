import Testing

@testable import EchoViewer

struct SmallChangeTests {
  @Test("a caret's blink or a spinner's turn doesn't keep the screen lit")
  func small() {
    // A caret's blink is a few hundred bytes, and a spinner's largest frame about 2.5 KB.
    #expect(!SmallChange.keepsScreenLit(bytes: 300))
    #expect(!SmallChange.keepsScreenLit(bytes: 2_999))
  }

  @Test("anything larger does")
  func larger() {
    #expect(SmallChange.keepsScreenLit(bytes: 3_000))
  }
}
