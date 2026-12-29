import Testing

@testable import EchoMobile

struct TalkSpacingTests {
  @Test(
    "what is said stands apart from a word or a closing mark before it, and only then",
    arguments: [
      ("", "Yes", "Yes"),
      ("hello", "world", " world"),
      ("Done.", "Next", " Next"),
      ("(see 4)", "and", " and"),
      ("hello ", "world", "world"),
      ("/usr/", "local", "local"),
      ("hello", ", world", ", world"),
      ("こんにちは", "世界", "世界"),
      ("สวัสดี", "ครับ", "ครับ"),
      ("Straße", "Zürich", " Zürich"),
      ("안녕", "세계", " 세계"),
    ]
  )
  func spacing(before: String, words: String, typed: String) {
    #expect(TalkSpacing.spaced(words, after: before) == typed)
  }
}
