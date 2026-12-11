import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct TextSendingTests {
  private func text(_ string: String) throws -> TextSending.Part {
    .text(try #require(TypedText(string)))
  }

  @Test("a line break goes as Return between two texts")
  func lineBreak() throws {
    #expect(try TextSending.parts("ls\ncd") == [text("ls"), .key(KeyCode.returnKey), text("cd")])
  }

  @Test("a tab goes as Tab")
  func tab() throws {
    #expect(try TextSending.parts("cd Doc\t") == [text("cd Doc"), .key(KeyCode.tab)])
  }

  @Test("a carriage return and a line feed together are one Return, and a carriage return alone one too")
  func carriageReturn() throws {
    #expect(try TextSending.parts("a\r\nb\rc") == [text("a"), .key(36), text("b"), .key(36), text("c")])
  }

  @Test("other control characters are dropped")
  func controls() throws {
    #expect(try TextSending.parts("a\u{7}b\u{1B}") == [text("ab")])
  }

  @Test("text longer than the wire's limit goes in pieces cut between characters")
  func long() throws {
    let family = "👨‍👩‍👧‍👦"
    let string = String(repeating: "a", count: TypedText.longest - 1) + family
    let parts = TextSending.parts(string)
    #expect(try parts == [text(String(repeating: "a", count: TypedText.longest - 1)), text(family)])
  }

  @Test("an emoji with a skin tone goes whole")
  func emoji() throws {
    #expect(try TextSending.parts("👍🏽") == [text("👍🏽")])
  }
}
