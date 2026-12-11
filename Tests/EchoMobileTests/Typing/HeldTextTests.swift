import Testing

@testable import EchoMobile

struct HeldTextTests {
  @Test("text typed while paused waits, with the note that says so")
  func paused() {
    var hold = HeldText()
    #expect(!hold.holds)
    _ = hold.pause(at: .seconds(10))
    #expect(hold.holds)
    #expect(hold.note == .paused)
  }

  @Test("the picture coming back stops holding and drops the paused note")
  func resumes() {
    var hold = HeldText()
    _ = hold.pause(at: .seconds(10))
    hold.resume()
    #expect(!hold.holds)
    #expect(hold.note == nil)
  }

  @Test("text sent just before a pause comes back with its note")
  func comesBack() {
    var hold = HeldText()
    hold.sent("make test", at: .seconds(9))
    let result = hold.pause(at: .seconds(10))
    #expect(result == "make test")
    hold.resume()
    #expect(hold.note == .mayNotHaveReached)
    hold.cleared()
    #expect(hold.note == nil)
  }

  @Test("text sent well before a pause stays sent")
  func staysSent() {
    var hold = HeldText()
    hold.sent("ls", at: .seconds(1))
    hold.sent("pwd", at: .seconds(8))
    let result = hold.pause(at: .seconds(10))
    #expect(result == "pwd")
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
