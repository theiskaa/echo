import Testing

@testable import EchoMobile

struct HeldTextTests {
  @Test("text typed while paused waits, with the note that says so")
  func paused() {
    var held = HeldText()
    #expect(!held.holds)
    _ = held.pause(at: .seconds(10))
    #expect(held.holds)
    #expect(held.note == .paused)
  }

  @Test("Send waits while paused and works once the picture is back, and nothing goes by itself")
  func resumes() {
    var held = HeldText()
    _ = held.pause(at: .seconds(10))
    held.resume()
    #expect(!held.holds)
    #expect(held.note == nil)
  }

  @Test("text sent just before a pause comes back with its note")
  func comesBack() {
    var held = HeldText()
    held.sent("make test", at: .seconds(9))
    let result = held.pause(at: .seconds(10))
    #expect(result == "make test")
    held.resume()
    #expect(held.note == .mayNotHaveReached)
    held.cleared()
    #expect(held.note == nil)
  }

  @Test("text sent well before a pause stays sent")
  func staysSent() {
    var held = HeldText()
    held.sent("ls", at: .seconds(1))
    held.sent("pwd", at: .seconds(8))
    let result = held.pause(at: .seconds(10))
    #expect(result == "pwd")
  }

  @Test("the end of the visit empties it, a pause never does")
  func ends() {
    var held = HeldText()
    held.sent("ls", at: .seconds(9))
    _ = held.pause(at: .seconds(10))
    held.dictation(true)
    held.ended()
    #expect(!held.holds)
    #expect(held.note == nil)
  }

  @Test("dictation holds what it writes until Send")
  func dictation() {
    var held = HeldText()
    held.dictation(true)
    #expect(held.holds)
    #expect(held.note == nil)
    held.dictation(false)
    #expect(!held.holds)
  }
}
