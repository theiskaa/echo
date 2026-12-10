import Testing

@testable import EchoViewer

struct SmallChangeTests {
  @Test("a caret's blink doesn't keep the screen lit")
  func blink() {
    // A caret's blink is a few hundred bytes.
    #expect(!SmallChange.keepsScreenLit(bytes: 300))
    #expect(!SmallChange.keepsScreenLit(bytes: 999))
  }

  @Test("a typed letter does")
  func letter() {
    // A typed letter is about 2.5 KB at QP 36.
    #expect(SmallChange.keepsScreenLit(bytes: 2_500))
    #expect(SmallChange.keepsScreenLit(bytes: 1_000))
  }
}
