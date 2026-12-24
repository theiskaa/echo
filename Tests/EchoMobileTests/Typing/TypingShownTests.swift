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

  // What the strip shows of "ls" typed in Live over a paused picture.
  private func typedOverPause(saysPaused: Bool) -> TypingShown {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.typed([.text("ls")], at: .seconds(11))
    return TypingShown(TypingBuffer(), hold, keyboardUp: true, pauseShows: saysPaused)
  }

  @Test("what is typed in Live over a pause shows only once the pause has lasted, never as text in a field")
  func aheadShowsOnceThePauseDoes() {
    #expect(!typedOverPause(saysPaused: false).holds)
    let shown = typedOverPause(saysPaused: true)
    #expect(shown.ahead?.text == "ls")
    #expect(shown.holds)
    #expect(!shown.drafts)
    #expect(shown.note == nil)
  }

  @Test("a pause that has lasted says that what is typed waits only where it waits in the field")
  func pausedNote() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    var buffer = TypingBuffer()
    #expect(TypingShown(buffer, hold, pauseShows: true).note == nil)
    buffer.holds = true
    _ = buffer.insert("ls")
    #expect(TypingShown(buffer, hold, pauseShows: true).note == .paused)
    #expect(TypingShown(buffer, hold).note == nil)
    hold.line = true
    #expect(TypingShown(TypingBuffer(), hold, pauseShows: true).note == .paused)
  }
}
