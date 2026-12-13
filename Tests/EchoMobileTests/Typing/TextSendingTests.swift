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

  @Test("a draft with a line break, a carriage return, a pair of them or a tab can't go as text alone")
  func draftKeys() {
    #expect(TextSending.problem("A\nB") == .lineBreak)
    #expect(TextSending.problem("A\n") == .lineBreak)
    #expect(TextSending.problem("A\r") == .lineBreak)
    #expect(TextSending.problem("A\r\nB") == .lineBreak)
    #expect(TextSending.problem("A\tB") == .tab)
  }

  @Test("a draft with a control character or a picture inside can't go, as it would be lost")
  func draftLosses() {
    #expect(TextSending.problem("A\u{7}B") == .unsendable)
    #expect(TextSending.problem("A\u{FFFC}B") == .picture)
  }

  @Test("a draft of plain text, joined emoji and mixed scripts goes whole")
  func draftClean() {
    #expect(TextSending.problem("git push --force-with-lease") == nil)
    #expect(TextSending.problem("👩🏽‍💻🇬🇪 café مرحبا hello") == nil)
  }

  @Test("a long draft of joined emoji goes in pieces that each end between characters, losing none")
  func longEmojiDraft() throws {
    let draft = String(repeating: "👩🏽‍💻", count: 500)
    #expect(TextSending.problem(draft) == nil)
    let pieces = TextSending.parts(draft)
      .compactMap { part -> String? in
        guard case .text(let text) = part else {
          return nil
        }
        return text.text
      }
    #expect(pieces.count > 1)
    #expect(pieces.joined() == draft)
  }

  @Test("q typed with ⌃⌘ held would lock the Mac, and with ⇧⌘ or ⌥⇧⌘ log out of it")
  func typedCutsOff() {
    #expect(TextSending.cutsOff(typing: "q", with: [.control, .command]) == .locks)
    #expect(TextSending.cutsOff(typing: "q", with: [.shift, .command]) == .logsOut)
    #expect(TextSending.cutsOff(typing: "q", with: [.option, .shift, .command, .capsLock]) == .logsOut)
    #expect(TextSending.cutsOff(typing: "q", with: .command) == nil)
    #expect(TextSending.cutsOff(typing: "q", with: [.control, .option, .command]) == nil)
  }

  @Test("a capital Q gains ⇧, and a character outside ASCII, other letters and longer text are never refused here")
  func typedCutsOffWhich() {
    #expect(TextSending.cutsOff(typing: "Q", with: .command) == .logsOut)
    #expect(TextSending.cutsOff(typing: "ü", with: .command) == nil)
    #expect(TextSending.cutsOff(typing: "й", with: [.control, .command]) == nil)
    #expect(TextSending.cutsOff(typing: "w", with: [.control, .command]) == nil)
    #expect(TextSending.cutsOff(typing: "qq", with: [.control, .command]) == nil)
  }
}
