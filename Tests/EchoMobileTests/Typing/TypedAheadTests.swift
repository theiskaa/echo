import Testing

@testable import EchoMobile

struct TypedAheadTests {
  private func typed(_ sent: [TypingBuffer.Sent]...) -> TypedAhead {
    var ahead = TypedAhead()
    for call in sent {
      ahead.add(call)
    }
    return ahead
  }

  @Test("what is typed goes as one text, a Return and a Tab as text in their places, so nothing held joins them")
  func joins() {
    let ahead = typed([.typed("l")], [.typed("s")], [.typed("\n")], [.text("git")], [.typed("\t")])
    #expect(ahead.text == "ls\ngit\t")
    #expect(
      ahead.sent == [
        .fix(deletes: 0, text: "ls"), .text("\n"), .fix(deletes: 0, text: "git"), .text("\t"),
      ]
    )
  }

  @Test("Delete takes back what was typed here first, then goes to the Mac for what was there already")
  func deletes() {
    var ahead = typed([.typed("a")], [.typed("👋🏽")], [.delete])
    #expect(ahead.text == "a")
    ahead.add([.delete, .delete])
    #expect(ahead.sent == [.fix(deletes: 1, text: "")])
    ahead.add([.typed("b")])
    #expect(ahead.sent == [.fix(deletes: 1, text: "b")])
  }

  @Test("a Delete after a Return goes after it, as the Mac's line may be another by then")
  func deletesAfterReturn() {
    #expect(typed([.typed("a")], [.typed("\n")], [.delete]).sent.last == .fix(deletes: 1, text: ""))
  }

  @Test("the keyboard's fix of a word replaces its end in what was typed here")
  func fixes() {
    #expect(typed([.text("teh")], [.fix(deletes: 2, text: "he")]).sent == [.fix(deletes: 0, text: "the")])
  }

  @Test("a Delete takes back a dot as it does the character it stands for")
  func deletesDots() {
    var ahead = typed([.typed("a")])
    ahead.add([.typed("👋🏽"), .text("bc"), .delete], hidden: true)
    #expect(ahead.text == "a••")
  }

  @Test("a Delete takes back one mark of a Thai letter, as it does on the Mac, and one dot")
  func deletesMark() {
    #expect(typed([.text("ที่")], [.delete]).text == "ที")
    var ahead = TypedAhead()
    ahead.add([.text("ที่"), .delete], hidden: true)
    #expect(ahead.text == "••")
  }

  @Test("what is typed and deleted again leaves nothing to go, nor to show, and Deletes alone show as one")
  func nothingLeft() {
    #expect(typed([.typed("a")], [.delete]).sent.isEmpty)
    #expect(typed([.typed("a")], [.delete]).text.isEmpty)
    #expect(typed([.typed("a")], [.delete, .delete, .delete]).text == "\u{8}")
  }
}
