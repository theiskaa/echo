import Testing

@testable import EchoMobile

struct TypingShownTests {
  @Test("the caret stands where the keyboard's selection ends in what waits, counted in characters past the tail")
  func caretInWhatWaits() {
    var buffer = TypingBuffer()
    _ = buffer.insert("ls ")
    buffer.holds = true
    _ = buffer.insert("héllo 👋🏽 there")
    #expect(TypingShown(buffer, HeldText()).caret == 13)
    buffer.select(5..<5)
    #expect(TypingShown(buffer, HeldText()).caret == 2)
  }

  @Test("with nothing waiting the caret stands at its start")
  func caretWithNothingWaiting() {
    var buffer = TypingBuffer()
    _ = buffer.insert("ls")
    #expect(TypingShown(buffer, HeldText()).caret == 0)
  }

  @Test("while an input method composes, the caret counts the composition with what waits")
  func caretWithComposition() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert("今日は")
    buffer.mark("てん", selected: 2..<2)
    #expect(TypingShown(buffer, HeldText()).caret == 5)
  }
}
