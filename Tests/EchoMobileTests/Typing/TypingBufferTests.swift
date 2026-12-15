import Testing

@testable import EchoMobile

struct TypingBufferTests {
  @Test("committed text goes at once and leaves nothing waiting")
  func commits() {
    var buffer = TypingBuffer()
    let sent = buffer.insert("hello")
    #expect(sent == [.text("hello")])
    #expect(buffer.unsent.isEmpty)
    #expect(buffer.text == "hello")
    #expect(buffer.selection == 5..<5)
  }

  @Test("a password field keeps no tail, so Delete is a plain Delete, and nothing typed while nothing goes waits")
  func secret() {
    var buffer = TypingBuffer()
    buffer.secret = true
    #expect(buffer.insert("pw") == [.text("pw")])
    #expect(buffer.text.isEmpty)
    #expect(buffer.deleteBackward() == [.delete])
    #expect(buffer.replace(0..<0, with: "x") == [.typed("x")])
    buffer.holds = true
    #expect(buffer.insert("p") == [.typed("p")])
    buffer.dropsSecret = true
    #expect(buffer.insert("secret").isEmpty)
    #expect(buffer.text.isEmpty)
  }

  @Test("committed text joins the tail, which keeps at most 64 characters")
  func tailLimit() {
    var buffer = TypingBuffer()
    _ = buffer.insert(String(repeating: "a", count: 60))
    #expect(!buffer.changedItself)
    _ = buffer.insert("bcdefg")
    #expect(buffer.tail == String(repeating: "a", count: 58) + "bcdefg")
    #expect(buffer.changedItself)
  }

  @Test("marked text stays until it is committed, then goes")
  func marked() {
    var buffer = TypingBuffer()
    buffer.mark("に", selected: 1..<1)
    buffer.mark("にほ", selected: 2..<2)
    #expect(buffer.marked == 0..<2)
    #expect(buffer.unsent == "にほ")
    let sent = buffer.insert("日本")
    #expect(sent == [.text("日本")])
    #expect(buffer.marked == nil)
    #expect(buffer.tail == "日本")
    buffer.mark("ご", selected: 1..<1)
    let committed = buffer.unmark()
    #expect(committed == [.typed("ご")])
    #expect(buffer.text == "日本ご")
  }

  @Test("Delete with nothing held sends Delete and shortens the tail")
  func deleteSends() {
    var buffer = TypingBuffer()
    _ = buffer.insert("ab")
    let deleted = buffer.deleteBackward()
    #expect(deleted == [.delete])
    #expect(buffer.text == "a")
    #expect(buffer.selection == 1..<1)
  }

  @Test("Delete with text held deletes it here")
  func deleteHeld() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert("ab")
    let deleted = buffer.deleteBackward()
    #expect(deleted.isEmpty)
    #expect(buffer.unsent == "a")
    buffer.mark("か", selected: 1..<1)
    let deletedAgain = buffer.deleteBackward()
    #expect(deletedAgain.isEmpty)
    #expect(buffer.unsent == "a")
    #expect(buffer.marked == nil)
  }

  @Test("Delete with the caret at the start of what waits deletes nothing, here or on the Mac")
  func deleteAtWaitingStart() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert("hi")
    buffer.holds = false
    buffer.select(0..<0)
    #expect(buffer.deleteBackward().isEmpty)
    #expect(buffer.waiting == "hi")
  }

  @Test("a fix reaching what was sent while dictation holds deletes there, and its words wait for Send")
  func replaceTailWhileHolding() {
    var buffer = TypingBuffer()
    _ = buffer.insert("hello ")
    buffer.holds = true
    _ = buffer.insert("world")
    #expect(buffer.replace(4..<11, with: "o World") == [.fix(deletes: 2, text: "")])
    #expect(buffer.tail == "hell")
    #expect(buffer.waiting == "o World")
  }

  @Test("a fix reaching what was sent while a composition stands keeps the composition where it is")
  func replaceTailWhileComposing() {
    var buffer = TypingBuffer()
    _ = buffer.insert("abc")
    buffer.mark("ka", selected: 2..<2)
    #expect(buffer.replace(1..<3, with: "X") == [.fix(deletes: 2, text: "")])
    #expect(buffer.text(in: buffer.marked ?? 0..<0) == "ka")
    #expect(buffer.waiting == "X")
  }

  @Test("a replacement that reaches the tail sends one Delete per character it takes, then the new text")
  func replaceTail() {
    var buffer = TypingBuffer()
    _ = buffer.insert("their car")
    let fixed = buffer.replace(0..<5, with: "there")
    #expect(fixed == [.fix(deletes: 9, text: "there car")])
    #expect(buffer.text == "there car")
    #expect(buffer.selection == 9..<9)
  }

  @Test(
    "a whole word the keyboard's held Delete takes at once is one Delete, its last character, and the keyboard is told"
  )
  func wordDeleteIsOneDelete() {
    var buffer = TypingBuffer()
    _ = buffer.insert("hello world")
    let deleted = buffer.replace(6..<11, with: "", deleting: true)
    #expect(deleted == [.delete])
    #expect(buffer.text == "hello worl")
    #expect(buffer.selection == 10..<10)
    #expect(buffer.changedItself)
  }

  @Test("a deletion inside what was sent while Delete is held is one Delete too, never a fix of many")
  func heldDeleteInsideTheTail() {
    var buffer = TypingBuffer()
    _ = buffer.insert("abc xyz ")
    let deleted = buffer.replace(4..<7, with: "", deleting: true)
    #expect(deleted == [.delete])
    #expect(buffer.text == "abc xyz")
    #expect(buffer.changedItself)
  }

  @Test("while Delete is held, a deletion reaching what was sent is one Delete even with a composition waiting")
  func heldDeleteWithComposition() {
    var buffer = TypingBuffer()
    _ = buffer.insert(String(repeating: "a", count: TypingBuffer.tailLimit))
    _ = buffer.deleteBackward()
    buffer.mark("か", selected: 1..<1)
    let deleted = buffer.replace(0..<(TypingBuffer.tailLimit - 1), with: "", deleting: true)
    #expect(deleted == [.delete])
    #expect(buffer.text == String(repeating: "a", count: TypingBuffer.tailLimit - 2) + "か")
    #expect(buffer.changedItself)
  }

  @Test("an empty range replaced with nothing deletes nothing, while Delete is held or not")
  func emptyReplacementChangesNothing() {
    for deleting in [true, false] {
      var buffer = TypingBuffer()
      _ = buffer.insert("abc")
      #expect(buffer.replace(1..<1, with: "", deleting: deleting).isEmpty)
      #expect(buffer.text == "abc")
    }
  }

  @Test("with no Delete held, a deletion of what was sent is a fix of exactly what it takes, with nothing held")
  func deletionIsAnExactFix() {
    var buffer = TypingBuffer()
    _ = buffer.insert("hello world")
    let fixed = buffer.replace(6..<11, with: "")
    #expect(fixed == [.fix(deletes: 5, text: "")])
    #expect(buffer.text == "hello ")
    #expect(!buffer.changedItself)
  }

  @Test("the double space's period replaces the space before the caret")
  func doubleSpace() {
    var buffer = TypingBuffer()
    _ = buffer.insert("word ")
    let fixed = buffer.replace(4..<5, with: ". ")
    #expect(fixed == [.fix(deletes: 1, text: ". ")])
    #expect(buffer.text == "word. ")
  }

  @Test("a replacement of an emoji sends one Delete for it")
  func replaceEmoji() {
    var buffer = TypingBuffer()
    _ = buffer.insert("ok 👍🏽")
    let fixed = buffer.replace(3..<7, with: "")
    #expect(fixed == [.fix(deletes: 1, text: "")])
    #expect(buffer.text == "ok ")
    _ = buffer.insert("🇬🇪")
    let deleted = buffer.deleteBackward()
    #expect(deleted == [.delete])
    #expect(buffer.text == "ok ")
  }

  @Test("a click, a row key, Return or a let go empties the tail")
  func forgets() {
    var buffer = TypingBuffer()
    _ = buffer.insert("ls")
    let forgot = buffer.forgetTail()
    #expect(forgot)
    #expect(buffer.text.isEmpty)
    let forgotAgain = buffer.forgetTail()
    #expect(!forgotAgain)
    _ = buffer.insert("cd docs")
    _ = buffer.insert("\n")
    #expect(buffer.tail.isEmpty)
    #expect(buffer.changedItself)
    _ = buffer.insert("a")
    _ = buffer.insert("\t")
    _ = buffer.insert("b")
    #expect(buffer.tail == "b")
  }

  @Test("text of several characters with a line break or tab inside waits here instead of pressing keys partway")
  func keysInsideWait() {
    var buffer = TypingBuffer()
    #expect(buffer.insert("a\tb").isEmpty)
    #expect(buffer.waiting == "a\tb")
    var other = TypingBuffer()
    other.mark("x", selected: 1..<1)
    #expect(other.insert("cd docs\nls").isEmpty)
    #expect(other.waiting == "cd docs\nls")
  }

  @Test("with an empty tail Delete is a plain Delete")
  func plainDelete() {
    var buffer = TypingBuffer()
    let deleted = buffer.deleteBackward()
    #expect(deleted == [.delete])
    let deletedAgain = buffer.deleteBackward()
    #expect(deletedAgain == [.delete])
    #expect(buffer.text.isEmpty)
  }

  @Test("while text waits, typing joins it")
  func joins() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert("hello")
    buffer.holds = false
    let sent = buffer.insert(" there")
    #expect(sent.isEmpty)
    #expect(buffer.waiting == "hello there")
    let taken = buffer.take()
    #expect(taken == "hello there")
    #expect(buffer.unsent.isEmpty)
    let sentAgain = buffer.insert("!")
    #expect(sentAgain == [.typed("!")])
  }

  @Test("Send takes what waits round a composition, which stays marked, its caret in place, after a full tail")
  func takeKeepsComposition() {
    var buffer = TypingBuffer()
    _ = buffer.insert(String(repeating: "x", count: TypingBuffer.tailLimit))
    buffer.holds = true
    _ = buffer.insert("ab")
    buffer.select(65..<65)
    buffer.mark("かな", selected: 1..<1)
    buffer.holds = false
    #expect(buffer.take() == "ab")
    #expect(buffer.unsent == "かな")
    #expect(buffer.marked == 64..<66)
    #expect(buffer.selection == 65..<65)
  }

  @Test("a replacement inside held text changes it here")
  func replaceHeld() {
    var buffer = TypingBuffer()
    _ = buffer.insert("sent ")
    buffer.holds = true
    _ = buffer.insert("their car")
    let fixed = buffer.replace(5..<10, with: "there")
    #expect(fixed.isEmpty)
    #expect(buffer.waiting == "there car")
    #expect(buffer.tail == "sent ")
  }

  @Test("positions count UTF-16 units, so an emoji takes two")
  func units() {
    var buffer = TypingBuffer()
    _ = buffer.insert("😀a")
    #expect(buffer.length == 3)
    #expect(buffer.text(in: 0..<2) == "😀")
    #expect(buffer.text(in: 2..<3) == "a")
  }

  @Test("the selection never leaves the text, and stays at its end while nothing waits")
  func selection() {
    var buffer = TypingBuffer()
    _ = buffer.insert("abc")
    buffer.select(0..<1)
    #expect(buffer.selection == 3..<3)
    buffer.holds = true
    _ = buffer.insert("de")
    buffer.select(0..<9)
    #expect(buffer.selection == 3..<5)
    #expect(buffer.text(in: 2..<99) == "cde")
  }

  @Test("text that may not have reached the Mac comes back ahead of what waits")
  func putsBack() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert(" later")
    buffer.putBack("sent")
    #expect(buffer.waiting == "sent later")
    buffer.clear()
    #expect(buffer.waiting.isEmpty)
  }

  @Test("a replacement of what was sent with a line break inside deletes there and waits, pressing no Return")
  func replaceTailWithBreakWaits() {
    var buffer = TypingBuffer()
    _ = buffer.insert("xx")
    #expect(buffer.replace(0..<2, with: "a\nb") == [.fix(deletes: 2, text: "")])
    #expect(buffer.tail.isEmpty)
    #expect(buffer.waiting == "a\nb")
  }

  @Test("a keyboard fix that puts a lone line break in place of sent text waits too, and presses no Return")
  func replaceTailWithLoneBreakWaits() {
    var buffer = TypingBuffer()
    _ = buffer.insert("abc")
    #expect(buffer.replace(2..<3, with: "\n") == [.fix(deletes: 1, text: "")])
    #expect(buffer.tail == "ab")
    #expect(buffer.waiting == "\n")
  }

  @Test("Delete in a password field goes to the Mac and leaves a line waiting here as it is")
  func secretDeleteKeepsWaiting() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert("draft")
    buffer.holds = false
    buffer.secret = true
    #expect(buffer.insert("p") == [.typed("p")])
    #expect(buffer.deleteBackward() == [.delete])
    #expect(buffer.waiting == "draft")
  }

  @Test(
    "a composition begun in a password field is never kept: what commits goes to the Mac, and a line waiting never takes it"
  )
  func secretCompositionDropped() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert("draft")
    buffer.holds = false
    buffer.secret = true
    buffer.mark("pw", selected: 2..<2)
    #expect(buffer.marked == nil)
    #expect(buffer.unsent == "draft")
    #expect(buffer.unmark().isEmpty)
    buffer.mark("pw", selected: 2..<2)
    #expect(buffer.insert("pw") == [.text("pw")])
    #expect(buffer.waiting == "draft")
    #expect(buffer.text == "draft")
  }

  @Test("typing over a selection in what waits replaces it, as does a composition begun there")
  func typingReplacesSelection() {
    var buffer = TypingBuffer()
    buffer.holds = true
    _ = buffer.insert("abc")
    buffer.select(1..<2)
    #expect(buffer.insert("x").isEmpty)
    #expect(buffer.waiting == "axc")
    #expect(buffer.selection == 2..<2)
    buffer.select(0..<1)
    buffer.mark("か", selected: 1..<1)
    #expect(buffer.unsent == "かxc")
    #expect(buffer.marked == 0..<1)
  }
}
