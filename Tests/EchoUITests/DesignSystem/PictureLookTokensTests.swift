import Testing

@testable import EchoUI

struct PictureLookTokensTests {
  @Test("the caret comes 16 points clear of a floating keyboard")
  func caretClearance() {
    #expect(PictureLook.tokens.caretClearance == 16)
  }
}
