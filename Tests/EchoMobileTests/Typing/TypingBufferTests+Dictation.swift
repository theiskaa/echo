import EchoWire
import Testing

@testable import EchoMobile

extension TypingBufferTests {
  // What the keyboard does as the person dictates, its ranges counted from where they began.
  enum Call {
    case insert(String)
    case replace(Range<Int>, with: String)
    case mark(String)
    case unmark
    // The keyboard is no longer dictation's.
    case over
  }

  // One way to give words, and how many Deletes they take on the Mac.
  struct Way: CustomTestStringConvertible {
    let testDescription: String
    let calls: [Call]
    let words: String
    let deletes: Int
  }

  // A field on the Mac, as what goes to it leaves it.
  private struct Field {
    var text = ""
    var deletes = 0
    var shortest = Int.max

    mutating func take(_ sent: [TypingBuffer.Sent]) {
      for item in sent {
        switch item {
        case .typed(let character): text.append(character)
        case .text(let typed): text += typed
        case .delete: fix(1, "")
        case .fix(let deletes, let typed): fix(deletes, typed)
        }
      }
    }

    private mutating func fix(_ count: Int, _ typed: String) {
      text = MacDelete.left(of: text, after: count)
      deletes += count
      shortest = min(shortest, text.count)
      text += typed
    }
  }

  private static let rain = "wanted to go home and sit down by the fire with a book and some tea until the rain stops"

  static let ways = [
    Way(
      testDescription: "pieces, each committed",
      calls: [.insert(" Hello"), .insert(" world"), .insert(".")],
      words: " Hello world.",
      deletes: 0
    ),
    Way(
      testDescription: "marked text that changes, then is committed",
      calls: [.mark(" Hello"), .mark(" Hello word"), .insert(" Hello world.")],
      words: " Hello world.",
      deletes: 0
    ),
    Way(
      testDescription: "marked text committed as it stands",
      calls: [.mark(" Hello"), .mark(" Hello world."), .unmark],
      words: " Hello world.",
      deletes: 0
    ),
    Way(
      testDescription: "the last words replaced",
      calls: [.insert(" I want to by"), .replace(11..<13, with: "buy it")],
      words: " I want to buy it",
      deletes: 1
    ),
    Way(
      testDescription: "all of it replaced by a longer text",
      calls: [.insert(" Hello"), .replace(0..<6, with: " Hello wor"), .replace(0..<10, with: " Hello, world")],
      words: " Hello, world",
      deletes: 4
    ),
    Way(
      testDescription: "a sentence as iOS 26.5 and 27.0 gave it, its guess taken back for the final words",
      calls: [
        .insert(" "), .replace(0..<1, with: " He"), .replace(0..<3, with: " Hello "),
        .replace(0..<7, with: " Hello world"), .replace(0..<12, with: " Yellow world is big"),
        .replace(0..<20, with: ""),
        .insert(" "), .insert("Hello world is big. "), .insert("i"), .replace(21..<22, with: "it is"),
        .replace(21..<26, with: ""), .insert("It is round."), .over,
      ],
      words: " Hello world is big. It is round.",
      deletes: 5
    ),
    Way(
      testDescription: "a sentence longer than the text kept to read back",
      calls: [
        .insert(" we want to go"), .replace(0..<14, with: " we " + rain), .replace(0..<92, with: ""), .insert(" "),
        .insert("We " + rain + "."), .over,
      ],
      words: " We " + rain + ".",
      deletes: 13
    ),
    Way(
      testDescription: "line breaks by themselves, one taken back and given again, one a guess that then goes on",
      calls: [
        .insert(" Dear Anna,"), .insert("\n"), .replace(11..<12, with: ""), .insert("\n"), .insert("\n"),
        .replace(12..<13, with: "\nHow are"), .replace(12..<20, with: ""), .insert("\nHow are you? "),
      ],
      words: " Dear Anna,\n\nHow are you? ",
      deletes: 0
    ),
    Way(
      testDescription: "Thai, where Delete takes one mark at a time",
      calls: [.insert(" สวัสดีครับ"), .replace(0..<11, with: " สวัสดีค่ะ")],
      words: " สวัสดีค่ะ",
      deletes: 4
    ),
    Way(
      testDescription: "line breaks inside a sentence, its guess taken back for the final words",
      calls: [
        .insert(" De"), .replace(0..<3, with: " Dear Ana\nhow are you"), .replace(0..<21, with: ""), .insert(" "),
        .insert("Dear Anna,\n\nHow are you? "), .insert("i"), .replace(26..<27, with: ""), .insert("I am well."),
      ],
      words: " Dear Anna,\n\nHow are you? I am well.",
      deletes: 2
    ),
    Way(
      testDescription: "the final words once the dictation is over",
      calls: [.insert(" Hello word"), .over, .replace(0..<11, with: ""), .insert(" Hello world.")],
      words: " Hello world.",
      deletes: 1
    ),
    Way(
      testDescription: "a last change in one call once the dictation is over",
      calls: [.insert(" Hello word"), .over, .replace(0..<11, with: " Hello world.")],
      words: " Hello world.",
      deletes: 1
    ),
  ]

  @Test(
    "however iOS gives dictated words, the Mac has them as they end, and only what differs was deleted",
    arguments: ways
  )
  func dictates(_ way: Way) {
    let typed = "Note:"
    // The keyboard's calls all within one wait for the rest of a change, then each with a wait of its own.
    for waits in [false, true] {
      var buffer = TypingBuffer()
      var field = Field()
      field.take(buffer.insert(typed))
      buffer.dictates = true
      for call in way.calls {
        switch call {
        case .insert(let words):
          field.take(buffer.insert(words))
        case .replace(let range, let words):
          let start = typed.count
          field.take(buffer.replace((start + range.lowerBound)..<(start + range.upperBound), with: words))
        case .mark(let words):
          buffer.mark(words, selected: 0..<0)
        case .unmark:
          field.take(buffer.unmark())
        case .over:
          buffer.dictates = false
        }
        if waits {
          field.take(buffer.settleDictated())
        }
      }
      field.take(buffer.settleDictated())
      #expect(field.text == typed + way.words)
      #expect(buffer.text == field.text)
      #expect(field.shortest >= typed.count)
      if !waits {
        #expect(field.deletes == way.deletes)
      }
    }
  }

  // A buffer where `words` were dictated.
  private func dictated(_ words: String, after typed: String = "") -> TypingBuffer {
    var buffer = TypingBuffer()
    _ = buffer.insert(typed)
    buffer.dictates = true
    _ = buffer.insert(words)
    return buffer
  }

  @Test("one letter said goes as a fix does, and as the key it is with a modifier of the row on, which is no text")
  func oneLetter() {
    var buffer = dictated("I")
    #expect(buffer.insert("q") == [.fix(deletes: 0, text: "q")])
    #expect(buffer.insert("q", held: .command) == [.typed("q")])
    #expect(buffer.text == "Iq")
    #expect(buffer.changedItself)
  }

  @Test("no modifier of the row goes with what iOS types by itself: a space, several letters or its final words")
  func modifierNotWithDictation() {
    var buffer = dictated("Hello")
    #expect(buffer.insert(" ", held: .command) == [.fix(deletes: 0, text: " ")])
    #expect(buffer.insert("wo", held: .command) == [.fix(deletes: 0, text: "wo")])
    _ = buffer.insert("a")
    _ = buffer.replace(8..<9, with: "")
    #expect(buffer.insert("I", held: .command).isEmpty)
    #expect(buffer.settleDictated() == [.fix(deletes: 1, text: "I")])
  }

  @Test("a Return or a Delete by hand goes after the change dictation still owes, and a letter after it goes too")
  func handKeyAfterChange() {
    let owed = TypingBuffer.Sent.fix(deletes: 1, text: "ld")
    var returned = dictated("Hello word")
    #expect(returned.replace(0..<10, with: "Hello world").isEmpty)
    #expect(returned.insert("\n") == [owed, .typed("\n")])
    var deleted = dictated("Hello word")
    _ = deleted.replace(0..<10, with: "Hello world")
    #expect(deleted.deleteBackward() == [owed, .delete])
    #expect(deleted.insert("d") == [.fix(deletes: 0, text: "d")])
  }

  @Test("whether iOS goes on with its guess or ends it after a key by hand, what went stays and only new words go")
  func guessAfterKey() {
    let guesses: [(inout TypingBuffer) -> [TypingBuffer.Sent]] = [
      { $0.replace(0..<5, with: "Hallo world") },
      { buffer in
        _ = buffer.replace(0..<5, with: "")
        return buffer.insert("Hallo world")
      },
    ]
    for guess in guesses {
      var shortcut = dictated("Hello")
      _ = shortcut.insert("c", held: .command)
      #expect(guess(&shortcut) == [.fix(deletes: 0, text: " world")])
      var returned = dictated("Hello")
      _ = returned.insert("\n", held: .shift)
      #expect(guess(&returned) == [.fix(deletes: 0, text: "world")])
      var deleted = dictated("Hello")
      _ = deleted.deleteBackward()
      #expect(guess(&deleted) == [.fix(deletes: 0, text: " world")])
    }
  }

  @Test("a word deleted by hand while the person dictates gives way to the one iOS then puts in its place")
  func wordDeleted() {
    var buffer = dictated("go to shop")
    for _ in "shop" {
      _ = buffer.deleteBackward()
    }
    #expect(buffer.replace(0..<6, with: "go to market") == [.fix(deletes: 0, text: "market")])
  }

  @Test("iOS taking back what it wrote before two quick Deletes by hand is no third Delete")
  func takenBackAfterDeletes() {
    var buffer = dictated("Hello word")
    _ = buffer.deleteBackward()
    _ = buffer.deleteBackward()
    #expect(buffer.replace(0..<10, with: "", deleting: true).isEmpty)
    #expect(buffer.insert("Hello world.").isEmpty)
  }

  @Test("what a Delete by hand leaves of what was dictated is read back after the dictation, for the next word's space")
  func deletedAsDictationEnds() {
    var buffer = dictated("Hello world")
    _ = buffer.deleteBackward()
    buffer.dictates = false
    _ = buffer.settleDictated()
    #expect(buffer.text == "Hello worl")
  }

  @Test("words iOS still has are not read back after a second Delete by hand, once the dictation is over")
  func deletedTwice() {
    var buffer = dictated("Hello world")
    _ = buffer.deleteBackward()
    #expect(buffer.replace(0..<10, with: "Hello world.").isEmpty)
    _ = buffer.deleteBackward()
    buffer.dictates = false
    _ = buffer.settleDictated()
    #expect(buffer.text.isEmpty)
  }

  @Test("a letter deleted by hand that iOS still has in its guess is not read back once the dictation is over")
  func deletedAndSaidOn() {
    var buffer = dictated("Hello world")
    _ = buffer.deleteBackward()
    #expect(buffer.replace(0..<10, with: "Hello world again") == [.fix(deletes: 0, text: " again")])
    buffer.dictates = false
    _ = buffer.settleDictated()
    #expect(buffer.text == " again")
  }

  @Test("words iOS puts in its guess before a Return or letter typed by hand go after it, each time, and it is no text")
  func guessBeforeKey() {
    var returned = dictated("Hello world")
    #expect(returned.insert("\n") == [.typed("\n")])
    #expect(returned.replace(0..<11, with: "Hello world again") == [.fix(deletes: 0, text: "again")])
    #expect(returned.insert("\n") == [.typed("\n")])
    #expect(returned.replace(0..<17, with: "Hello world again and") == [.fix(deletes: 0, text: "and")])
    #expect(returned.text == "Hello world again and")
    var lettered = dictated("Hello world")
    #expect(lettered.insert("x") == [.fix(deletes: 0, text: "x")])
    #expect(lettered.replace(0..<11, with: "Hello world again") == [.fix(deletes: 0, text: " again")])
    #expect(lettered.text == "Hello world again")
    var spaced = dictated("Hello world")
    #expect(spaced.insert(" ") == [.fix(deletes: 0, text: " ")])
    #expect(spaced.replace(0..<11, with: "Hello world again") == [.fix(deletes: 0, text: "again")])
  }

  @Test("a letter typed by hand while a changed word waits goes once, after that word, and the next words after it")
  func keyBeforeChange() {
    var buffer = dictated("Hello word")
    #expect(buffer.replace(0..<10, with: "Hello world").isEmpty)
    #expect(buffer.insert("x").isEmpty)
    #expect(
      buffer.replace(0..<11, with: "Hello world again") == [
        .fix(deletes: 1, text: "ldx"), .fix(deletes: 0, text: " again"),
      ]
    )
    #expect(buffer.text == "Hello world again")
  }

  @Test("a line break left in a guess is pressed once the dictation is over, and only the line after it is read back")
  func lineBreakAtEnd() {
    var buffer = dictated("Dear Anna")
    #expect(buffer.replace(0..<9, with: "Dear Anna\nhow are you").isEmpty)
    buffer.dictates = false
    #expect(buffer.settleDictated() == [.typed("\n"), .fix(deletes: 0, text: "how are you")])
    #expect(buffer.text == "how are you")
  }

  @Test("a line break said by itself is pressed once, though iOS takes it back and types it once the dictation is over")
  func lineBreakTypedLate() {
    var buffer = dictated("Dear Anna,")
    #expect(buffer.insert("\n") == [.typed("\n")])
    buffer.dictates = false
    #expect(buffer.replace(10..<11, with: "").isEmpty)
    #expect(buffer.insert("\n").isEmpty)
    #expect(buffer.settleDictated().isEmpty)
    #expect(buffer.insert("\n") == [.typed("\n")])
  }

  @Test("words typed before a dictation stay on the Mac however iOS changes them, and the keyboard fixes them no more")
  func typedBefore() {
    var buffer = dictated(" world", after: "Helo")
    #expect(buffer.replace(0..<10, with: "Hello world").isEmpty)
    buffer.dictates = false
    _ = buffer.settleDictated()
    #expect(buffer.text == " world")
  }

  @Test("a held Delete that takes a dictated word at once deletes one character a call, and no more after it")
  func heldDelete() {
    var buffer = dictated("Hello world")
    #expect(buffer.replace(6..<11, with: "", deleting: true) == [.delete])
    #expect(buffer.settleDictated().isEmpty)
  }

  @Test("a line sent from the strip after a dictation never goes again as the keyboard fixes the words before it")
  func lineAfterDictation() {
    var buffer = dictated("teh cat")
    buffer.dictates = false
    _ = buffer.settleDictated()
    buffer.putBack(" sat")
    _ = buffer.take()
    #expect(buffer.replace(0..<3, with: "the") == [.fix(deletes: 11, text: "the cat sat")])
  }

  @Test("dictated text stays to be read where the Mac's caret may have moved, and is forgotten as the dictation ends")
  func movedWhileDictating() {
    var buffer = dictated("Hello")
    let changed = buffer.forgetTail(.move)
    #expect(!changed)
    #expect(buffer.replace(0..<5, with: "Hallo world") == [.fix(deletes: 0, text: "world")])
    #expect(buffer.text == "Hallo world")
    buffer.dictates = false
    #expect(buffer.settleDictated().isEmpty)
    #expect(buffer.text == "world")
    #expect(buffer.changedItself)
  }

  @Test("after words that went whole the keyboard finds none of them to fix, and what is typed by hand goes as typed")
  func typingAfterWhole() {
    var buffer = TypingBuffer()
    buffer.dictatesWhole = true
    buffer.dictates = true
    #expect(buffer.insert("hello").isEmpty)
    #expect(buffer.owes)
    buffer.dictates = false
    #expect(buffer.settleDictated() == [.fix(deletes: 0, text: "hello")])
    #expect(buffer.text.isEmpty)
    #expect(buffer.insert("a") == [.typed("a")])
  }

  @Test("a second dictation changes nothing the first typed")
  func secondDictation() {
    var buffer = dictated("Hello")
    buffer.dictates = false
    _ = buffer.settleDictated()
    buffer.dictates = true
    #expect(buffer.replace(0..<5, with: "Hallo there") == [.fix(deletes: 0, text: " there")])
  }

  @Test("after a dictation the keyboard fixes all of the text again, and the next key by hand cuts it to its last 64")
  func typingAfterDictation() {
    var buffer = dictated(" " + String(repeating: "a", count: 80), after: "teh")
    buffer.dictates = false
    _ = buffer.settleDictated()
    _ = buffer.replace(0..<3, with: "the")
    #expect(buffer.settleDictated() == [.fix(deletes: 83, text: "he " + String(repeating: "a", count: 80))])
    #expect(buffer.insert("b") == [.typed("b")])
    #expect(buffer.tail == String(repeating: "a", count: 63) + "b")
  }
}
