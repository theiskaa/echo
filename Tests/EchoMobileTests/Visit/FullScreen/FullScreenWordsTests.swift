import Testing

@testable import EchoMobile

struct FullScreenWordsTests {
  @Test("the first note speaks of the handle only where one stands")
  func handle() {
    var choice = FullScreenChoice()
    let tapped = note(choice, controls: true)
    #expect(tapped.contains("handle"))
    choice.handles = false
    let slid = note(choice, controls: true)
    #expect(!slid.contains("handle"))
  }

  @Test("the first note names a side that brings the keyboard, but not to who watches, as it brings Take Control then")
  func named() {
    var choice = FullScreenChoice()
    choice.set(.keyboard, at: .leading)
    let controlling = note(choice, controls: true)
    let watching = note(choice, controls: false)
    #expect(controlling.contains("the keyboard"))
    #expect(!watching.contains("the keyboard"))
  }

  @Test("the first note says nothing of bringing back what stays, as with VoiceOver")
  func staying() {
    let note = FullScreenWords.how(FullScreenChoice(), controls: true, stays: true)
    #expect(note.title == "These stay at the sides" && !note.words.contains("bring"))
  }

  private func note(_ choice: FullScreenChoice, controls: Bool) -> String {
    let note = FullScreenWords.how(choice, controls: controls, stays: false)
    return note.words
  }
}
