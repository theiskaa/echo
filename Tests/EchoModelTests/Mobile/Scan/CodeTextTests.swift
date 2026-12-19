import Testing

@testable import EchoModel

struct CodeTextTests {
  @Test("a code's text shows in no description, reflection or dump of what carries it, so no log can hold it")
  func neverShown() {
    let secret = "ECHO c2VjcmV0"
    let event = MobileEvent.scan(.read(CodeText(secret)))
    var dumped = ""
    dump(event, to: &dumped)
    for words in [String(describing: event), String(reflecting: event), dumped, "\(CodeText(secret))"] {
      #expect(!words.contains("c2VjcmV0"))
      #expect(!words.contains("ECHO"))
    }
    #expect(CodeText(secret).text == secret)
  }
}
