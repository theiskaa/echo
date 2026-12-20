import Testing

@testable import EchoFront

struct AskTimeTests {
  @Test("each answer moves the time believed a quarter of the way to it, from a little over a fast link's")
  func learnsSlowly() {
    var time = AskTime()
    #expect(time.answer == .milliseconds(120))
    time.asked(at: .seconds(10))
    time.answered(at: .seconds(10) + .milliseconds(520))
    #expect(time.answer == .milliseconds(220))
  }

  @Test("a picture with no ask waiting, or one past a second after it, teaches nothing")
  func onlyAnswers() {
    var time = AskTime()
    time.answered(at: .seconds(3))
    time.asked(at: .seconds(4))
    time.answered(at: .seconds(6))
    time.answered(at: .seconds(6) + .milliseconds(50))
    #expect(time.answer == AskTime.first)
  }
}
