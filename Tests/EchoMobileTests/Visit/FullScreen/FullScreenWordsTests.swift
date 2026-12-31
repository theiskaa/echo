import Testing

@testable import EchoMobile

struct FullScreenWordsTests {
  @Test("the first note speaks of the handle only where one stands")
  func handle() {
    for handle in [true, false] {
      let note = FullScreenWords.how(handle: handle, stays: false)
      #expect(note.words.contains("handle") == handle)
    }
  }

  @Test("the first note says nothing of bringing back what stays, as with VoiceOver")
  func staying() {
    let note = FullScreenWords.how(handle: true, stays: true)
    #expect(note.title == "These stay at the sides" && !note.words.contains("bring"))
  }
}
