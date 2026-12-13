import Testing

@testable import EchoMobile

struct HeldTextTests {
  @Test("text typed while paused waits, with the note that says so")
  func paused() {
    var hold = HeldText()
    #expect(!hold.holds)
    hold.pause(at: .seconds(10))
    #expect(hold.holds)
    #expect(hold.note == .paused)
  }

  @Test("the picture coming back stops holding and drops the paused note")
  func resumes() {
    var hold = HeldText()
    hold.pause(at: .seconds(10))
    hold.resume()
    #expect(!hold.holds)
    #expect(hold.note == nil)
  }

  @Test("each send just before a pause is kept apart, with whether Return was asked for, and nothing else changes")
  func keptApart() {
    var hold = HeldText()
    hold.sent("make", returned: true, at: .seconds(9))
    hold.sent("test", returned: false, at: .milliseconds(9500))
    hold.pause(at: .seconds(10))
    #expect(hold.attempts == [.init(text: "make", returned: true), .init(text: "test", returned: false)])
    hold.resume()
    #expect(hold.note == nil)
    #expect(hold.attempts.count == 2)
  }

  @Test("a send exactly at the cutoff before a pause is uncertain, and one just past it stays sent")
  func cutoff() {
    var hold = HeldText()
    hold.sent("ls", returned: true, at: .seconds(8) - .milliseconds(1))
    hold.sent("pwd", returned: true, at: .seconds(8))
    hold.pause(at: .seconds(10))
    #expect(hold.attempts == [.init(text: "pwd", returned: true)])
  }

  @Test("Clear leaves the uncertain sends, and each goes by its own discard")
  func discards() {
    var hold = HeldText()
    hold.sent("a", returned: false, at: .seconds(9))
    hold.sent("b", returned: true, at: .seconds(9))
    hold.pause(at: .seconds(10))
    hold.cleared()
    #expect(hold.attempts.count == 2)
    #expect(hold.dropAttempt(0) == .init(text: "a", returned: false))
    #expect(hold.attempts == [.init(text: "b", returned: true)])
    #expect(hold.dropAttempt(5) == nil)
  }

  @Test("dictation holds what it writes until Send")
  func dictation() {
    var hold = HeldText()
    hold.dictating = true
    #expect(hold.holds)
    #expect(hold.note == nil)
    hold.dictating = false
    #expect(!hold.holds)
  }
}
