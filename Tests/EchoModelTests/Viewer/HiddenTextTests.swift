import Testing

@testable import EchoModel

struct HiddenTextTests {
  @Test("a code's text or a password shows in no description or dump of what carries it, so no log holds it")
  func neverShown() {
    let secret = HiddenText("ECHO c2VjcmV0")
    let events: [Any] = [secret, MobileEvent.scan(.read(secret)), ViewerEvent.unlock(secret)]
    for event in events {
      var dumped = ""
      dump(event, to: &dumped)
      for words in [String(describing: event), String(reflecting: event), dumped] {
        #expect(!words.contains("c2VjcmV0"))
        #expect(!words.contains("ECHO"))
      }
    }
  }
}
