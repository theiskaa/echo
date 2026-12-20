import EchoLink
import EchoWire
import Testing

@testable import EchoFront

struct CommittedTextTests {
  private func text(_ string: String) throws -> CommittedText.Part {
    .text(try #require(TypedText(string)))
  }

  @Test("a line break goes as Return between two texts")
  func lineBreak() throws {
    #expect(try CommittedText.parts("ls\ncd") == [text("ls"), .key(KeyCode.returnKey), text("cd")])
  }

  @Test("a tab goes as Tab")
  func tab() throws {
    #expect(try CommittedText.parts("cd Doc\t") == [text("cd Doc"), .key(KeyCode.tab)])
  }

  @Test("a carriage return and a line feed together are one Return, and a carriage return alone one too")
  func carriageReturn() throws {
    #expect(
      try CommittedText.parts("a\r\nb\rc") == [
        text("a"), .key(KeyCode.returnKey), text("b"), .key(KeyCode.returnKey), text("c"),
      ]
    )
  }

  @Test("other control characters are dropped")
  func controls() throws {
    #expect(try CommittedText.parts("a\u{7}b\u{1B}") == [text("ab")])
  }

  @Test("text longer than the wire's limit goes in pieces cut between characters")
  func long() throws {
    let family = "👨‍👩‍👧‍👦"
    let string = String(repeating: "a", count: TypedText.longest - 1) + family
    let parts = CommittedText.parts(string)
    #expect(try parts == [text(String(repeating: "a", count: TypedText.longest - 1)), text(family)])
  }

  @Test("an emoji with a skin tone goes whole")
  func emoji() throws {
    #expect(try CommittedText.parts("👍🏽") == [text("👍🏽")])
  }

  @Test("q typed with ⌃⌘ held would lock the Mac, and with ⇧⌘ or ⌥⇧⌘ log out of it")
  func typedCutsOff() {
    #expect(CommittedText.cutsOff(typing: "q", with: [.control, .command]) == .locks)
    #expect(CommittedText.cutsOff(typing: "q", with: [.shift, .command]) == .logsOut)
    #expect(CommittedText.cutsOff(typing: "q", with: [.option, .shift, .command, .capsLock]) == .logsOut)
    #expect(CommittedText.cutsOff(typing: "q", with: .command) == nil)
    #expect(CommittedText.cutsOff(typing: "q", with: [.control, .option, .command]) == nil)
  }

  @Test("a capital Q gains ⇧, and a character outside ASCII, other letters and longer text are never refused here")
  func typedCutsOffWhich() {
    #expect(CommittedText.cutsOff(typing: "Q", with: .command) == .logsOut)
    #expect(CommittedText.cutsOff(typing: "ü", with: .command) == nil)
    #expect(CommittedText.cutsOff(typing: "й", with: [.control, .command]) == nil)
    #expect(CommittedText.cutsOff(typing: "w", with: [.control, .command]) == nil)
    #expect(CommittedText.cutsOff(typing: "qq", with: [.control, .command]) == nil)
  }

  @Test("every chord of the four modifiers, with caps lock and fn or without, cuts off with q only as three chords do")
  func everyChordWithQ() {
    let lowercase: [Modifiers: CutOff] = [
      [.control, .command]: .locks, [.shift, .command]: .logsOut, [.option, .shift, .command]: .logsOut,
    ]
    let uppercase: [Modifiers: CutOff] = [
      .command: .logsOut, [.shift, .command]: .logsOut, [.option, .command]: .logsOut,
      [.option, .shift, .command]: .logsOut,
    ]
    for bits in 0..<16 {
      let chord = Modifiers(rawValue: UInt8(bits))
      for extra in [[], .capsLock, .function, [.capsLock, .function]] as [Modifiers] {
        let held = chord.union(extra)
        #expect(CommittedText.cutsOff(typing: "q", with: held) == lowercase[chord])
        #expect(CommittedText.cutsOff(typing: "Q", with: held) == uppercase[chord])
      }
    }
  }

  @Test("only q and Q are judged here: other scripts, composed letters and controls are left to the shared Mac")
  func otherCharactersNeverCutOff() {
    for text in ["й", "ქ", "q\u{301}", "Q\u{301}", "\t", "\n", "\r\n", "ｑ", " q", "q "] {
      #expect(CommittedText.cutsOff(typing: text, with: [.control, .command]) == nil)
      #expect(CommittedText.cutsOff(typing: text, with: [.shift, .command]) == nil)
    }
  }

  @Test("a tab and each line ending press their key, and a composed character goes whole as text")
  func keysAndComposed() throws {
    #expect(CommittedText.key("\t") == KeyCode.tab)
    #expect(CommittedText.key("\n") == KeyCode.returnKey)
    #expect(CommittedText.key("\r") == KeyCode.returnKey)
    #expect(CommittedText.key("\r\n") == KeyCode.returnKey)
    #expect(CommittedText.key("q") == nil)
    #expect(CommittedText.parts("e\u{301}") == [.text(try #require(TypedText("e\u{301}")))])
    #expect(CommittedText.parts("\u{1100}\u{1161}") == [.text(try #require(TypedText("\u{1100}\u{1161}")))])
  }
}
