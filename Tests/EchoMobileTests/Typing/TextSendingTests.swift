import EchoFront
import EchoWire
import Testing

@testable import EchoMobile

struct TextSendingTests {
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
    let pieces = CommittedText.parts(draft)
      .compactMap { part -> String? in
        guard case .text(let text) = part else {
          return nil
        }
        return text.text
      }
    #expect(pieces.count > 1)
    #expect(pieces.joined() == draft)
  }
}
