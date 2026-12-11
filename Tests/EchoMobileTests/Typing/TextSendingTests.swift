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
    #expect(
      try TextSending.parts("a\r\nb\rc") == [
        text("a"), .key(KeyCode.returnKey), text("b"), .key(KeyCode.returnKey), text("c"),
      ]
    )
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

  @Test("q typed with ⌃⌘ held would lock the Mac, and with ⇧⌘ or ⌥⇧⌘ log out of it")
  func typedCutsOff() {
    #expect(TextSending.cutsOff(typing: "q", with: [.control, .command]) == .locks)
    #expect(TextSending.cutsOff(typing: "q", with: [.shift, .command]) == .logsOut)
    #expect(TextSending.cutsOff(typing: "q", with: [.option, .shift, .command, .capsLock]) == .logsOut)
    #expect(TextSending.cutsOff(typing: "q", with: .command) == nil)
    #expect(TextSending.cutsOff(typing: "q", with: [.control, .option, .command]) == nil)
  }

  @Test("a capital Q gains ⇧, and a character outside ASCII may be the Q key, but other letters and longer text never")
  func typedCutsOffWhich() {
    #expect(TextSending.cutsOff(typing: "Q", with: .command) == .logsOut)
    #expect(TextSending.cutsOff(typing: "й", with: [.control, .command]) == .locks)
    #expect(TextSending.cutsOff(typing: "Й", with: .command) == .logsOut)
    #expect(TextSending.cutsOff(typing: "w", with: [.control, .command]) == nil)
    #expect(TextSending.cutsOff(typing: "qq", with: [.control, .command]) == nil)
  }
}
