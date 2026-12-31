import Testing

@testable import EchoMobile

struct WordAtTests {
  private func word(at letter: Int, in text: String) -> String? {
    let units = Array(text.utf16)
    return WordAt.word(at: letter, in: text)
      .map { String(decoding: units[$0], as: UTF16.self) }
  }

  @Test("a letter's word is the whole one, an apostrophe and letters of more than one unit in it, and no mark round it")
  func whole() {
    let text = "👨‍👩‍👧 don’t, naïve one."
    #expect([2, 5, 6].map { word(at: $0, in: text) } == ["don’t", "don’t", "don’t"])
    #expect(word(at: 11, in: text) == "naïve")
    #expect(word(at: 17, in: text) == "one")
  }

  @Test("a space or a mark gives the word before it, and before every word the first")
  func between() {
    #expect(word(at: 5, in: "hello, you") == "hello")
    #expect(word(at: 6, in: "hello, you") == "hello")
    #expect(word(at: 0, in: "“hello” you") == "hello")
    #expect(word(at: 0, in: "…") == nil)
  }

  @Test("words written with no space between them are words of their own")
  func unspaced() {
    #expect(word(at: 3, in: "今日は天気です") == "天気")
  }
}
