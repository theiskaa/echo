import Testing

@testable import EchoMobile

struct CaretFollowTests {
  @Test("the person's pan pauses the caret until the next key")
  func panPauses() {
    var follow = CaretFollow()
    #expect(follow.follows(at: .seconds(1), keyboardUp: true))
    follow.handMoved()
    #expect(!follow.follows(at: .seconds(2), keyboardUp: true))
    follow.typed(at: .seconds(3))
    #expect(follow.follows(at: .seconds(3), keyboardUp: true))
  }

  @Test("a caret moving by itself moves nothing")
  func caretAloneMovesNothing() {
    let follow = CaretFollow()
    #expect(!follow.follows(at: .seconds(10), keyboardUp: false))
  }

  @Test("a key typed on a hardware keyboard follows the caret for a moment after")
  func hardwareKeys() {
    var follow = CaretFollow()
    follow.typed(at: .seconds(10))
    #expect(follow.follows(at: .seconds(11), keyboardUp: false))
    #expect(!follow.follows(at: .seconds(10) + CaretFollow.typingWindow, keyboardUp: false))
  }
}
