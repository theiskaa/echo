import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// Words dictated in Live, which go to the Mac as iOS gives them and change there as iOS changes them.
@MainActor
struct StageInputDictationTests {
  private let clock = ManualClock()

  private func text(_ text: String) throws -> InputMessage {
    .text(try #require(TypedText(text)))
  }

  private func deletes(_ count: Int) throws -> [InputMessage] {
    try Array(repeating: [.key(KeyCode.delete, true), .key(KeyCode.delete, false)], count: count)
      .flatMap { $0 }
  }

  // Input that has controlled Studio a while, so nothing that went as control began may still be on its way, as the
  // person dictates `words`.
  private func dictating(_ words: String, typesLate: Bool = true) -> (StageInput, Recorder<InputMessage>) {
    let made = StageInput.controlling(clock: clock, typesLate: typesLate)
    clock.advance(by: HeldText.late * 2)
    made.0.dictating(true)
    made.0.type(words)
    return made
  }

  // iOS takes back `guess`, which starts the text, and gives `words` for it.
  private func change(_ guess: String, to words: String, in input: StageInput) {
    input.typeReplacing(0..<guess.utf16.count, with: "")
    input.type(words)
  }

  // Nothing more of a change comes for as long as it waits.
  private func rest(_ input: StageInput, for wait: Duration = DictatedText.settling) async throws {
    let settles = try #require(input.dictationSettles)
    await clock.until(asleep: wait)
    clock.advance(by: wait)
    await settles.value
  }

  // The microphone is off, and no more words come for as long as the last ones may.
  private func over(_ input: StageInput) async throws {
    let ends = try #require(input.dictationEnds)
    await clock.until(asleep: DictatedText.phrase)
    clock.advance(by: DictatedText.phrase)
    await ends.value
  }

  // The Mac says what its focus is on, newly placed with each `turn`.
  private func focus(on field: Focus.Field, turn: UInt8, in input: StageInput) {
    input.fieldHeard(Focus(window: nil, caret: nil, field: field, turn: turn))
  }

  @Test("a sentence's final words go as one fix once no more of them comes, with nothing in the strip")
  func finalWords() async throws {
    let (input, sent) = dictating("It costs two")
    change("It costs two", to: "It costs $2.", in: input)
    #expect(try sent.all == [text("It costs two")])
    try await rest(input)
    #expect(try sent.all == [text("It costs two")] + deletes(3) + [text("$2.")])
    #expect(!input.typed.holds)
    #expect(clock.sleeping == 0)
  }

  @Test("a change still waiting for the rest of it goes before a click, which may move the Mac's caret")
  func changeBeforeClick() throws {
    let (input, sent) = dictating("Hello word")
    change("Hello word", to: "Hello world", in: input)
    _ = input.clickBegins(at: .zero, in: CGSize(width: 100, height: 100), by: .touch)
    #expect(try sent.all == [text("Hello word")] + deletes(1) + [text("ld")])
  }

  @Test("a change the last dictation still owes goes as the next one begins")
  func changeBeforeNextDictation() throws {
    let (input, sent) = dictating("Hello word")
    change("Hello word", to: "Hello world", in: input)
    input.dictating(false)
    input.dictating(true)
    #expect(try sent.all == [text("Hello word")] + deletes(1) + [text("ld")])
  }

  @Test("once the field takes a password, a change dictation still owes never goes, and nothing dictated is kept")
  func changeNotForPassword() throws {
    let (input, sent) = dictating("Hello word")
    change("Hello word", to: "Hello world", in: input)
    input.secret = true
    #expect(try sent.all == [text("Hello word")])
    #expect(input.words.buffer.text.isEmpty)
  }

  @Test("once the Mac's focus moved, a change to what went before is left out, and the next word begins there")
  func focusMoved() async throws {
    let (input, sent) = dictating("Hello word")
    focus(on: .text, turn: 1, in: input)
    change("Hello word", to: "Hello world", in: input)
    focus(on: .text, turn: 2, in: input)
    try await rest(input)
    #expect(try sent.all == [text("Hello word")])
    input.typeReplacing(0..<11, with: "Hello, world bye")
    #expect(try sent.all == [text("Hello word"), text("bye")])
  }

  @Test("what was dictated before a new session is left as it is, and the next sentence goes")
  func newSession() throws {
    let (input, sent) = dictating("Hello word")
    input.focusStartsOver()
    change("Hello word", to: "Hello world.", in: input)
    input.type(" Bye")
    #expect(try sent.all == [text("Hello word"), text("Bye")])
  }

  @Test("nothing iOS adds to a sentence goes after a key of the row, which a modifier isn't")
  func keyInSentence() throws {
    let (input, sent) = dictating("See you to")
    input.tapRow(.shift)
    input.typeReplacing(0..<10, with: "See you tom")
    #expect(try sent.all.contains(text("m")))
    input.tapRow(.tab)
    let before = sent.all.count
    change("See you tom", to: "See you tomorrow.", in: input)
    #expect(sent.all.count == before)
  }

  @Test("after a Delete of the row, a hardware comma or ⌘S in a sentence its next word goes with the space before it")
  func keysInSentence() throws {
    let commandFlag = 1 << 20
    let ways: [[(StageInput) -> Void]] = [
      [{ $0.tapRow(.delete) }],
      [{ _ = $0.began(.test(0x36, 0, ",")) }],
      [{ _ = $0.began(.test(0xE3, commandFlag)) }, { _ = $0.began(.test(0x16, commandFlag, "s")) }],
    ]
    for way in ways {
      let (input, sent) = dictating("Hello word")
      for act in way {
        act(input)
      }
      let before = sent.all.count
      change("Hello word", to: "Hello world again.", in: input)
      let after = sent.all.dropFirst(before)
      #expect(try after.contains(text(" again.")))
      #expect(try !after.contains(.key(KeyCode.delete, true)))
    }
  }

  @Test(
    "last words that come once the microphone is off never go where the Mac's focus moved since, for a password too",
    arguments: [Focus.Field.text, .secret]
  )
  func lastWordsLate(field: Focus.Field) async throws {
    let (input, sent) = dictating("Hello word")
    focus(on: .text, turn: 1, in: input)
    input.dictating(false)
    focus(on: field, turn: 2, in: input)
    change("Hello word", to: "Hello world.", in: input)
    try await over(input)
    #expect(try sent.all == [text("Hello word")])
    #expect(input.words.buffer.text.isEmpty)
  }

  @Test("a key typed by hand as the microphone goes off goes at once, even for a password, and ends the dictation")
  func keyAfterMicrophone() throws {
    let (input, sent) = dictating("Hello")
    input.dictating(false)
    input.secret = true
    input.type("a")
    #expect(try sent.all == [text("Hello"), text("a")])
    #expect(!input.words.hold.dictating)
  }

  @Test("where the Mac's focus is on no text a phrase goes once, a second after its last change, and never a Delete")
  func onNoText() async throws {
    let (input, sent) = dictating("Hello word")
    focus(on: .notText, turn: 1, in: input)
    input.typeReplacing(0..<10, with: "Hello world it")
    try await rest(input, for: DictatedText.phrase)
    clock.advance(by: DictatedText.settling)
    input.typeReplacing(0..<14, with: "Hello world it is")
    clock.advance(by: DictatedText.phrase - DictatedText.settling)
    input.typeReplacing(0..<17, with: "Hello world it is late")
    #expect(try sent.all == [text("Hello word"), text(" it")])
    try await rest(input, for: DictatedText.phrase)
    #expect(try sent.all == [text("Hello word"), text(" it"), text(" is late")])
  }

  @Test("a key by hand once the microphone is off goes at once, by itself, after a phrase that waits for iOS")
  func keyAfterPhrase() throws {
    let (input, sent) = dictating("Hello")
    focus(on: .notText, turn: 1, in: input)
    input.typeReplacing(0..<5, with: "Hello there")
    input.dictating(false)
    input.type("j")
    #expect(try sent.all == [text("Hello"), text(" there"), text("j")])
  }

  @Test("one Delete by hand as iOS takes its guess back for the final words never sends the sentence twice")
  func deleteBeforeFinalWords() throws {
    let (input, sent) = dictating("Hello word")
    input.typeDelete()
    change("Hello word", to: "Hello world.", in: input)
    #expect(try sent.all == [text("Hello word"), .key(KeyCode.delete, true)])
  }

  @Test("a letter typed while the person dictates goes with the row's modifier, which it uses up, and the words go on")
  func letterWithModifier() throws {
    let (input, sent) = dictating("Hello")
    input.tapRow(.command)
    let before = sent.all.count
    input.type("c")
    input.typeReplacing(0..<5, with: "Hello world")
    #expect(try sent.all.dropFirst(before) == [text("c"), .key(KeyCode.leftCommand, false), text(" world")])
  }

  @Test("Line begun in a sentence, though a Delete by hand came first, takes nothing of it, and all of the next one")
  func lineInSentence() throws {
    for deletes in [false, true] {
      let (input, sent) = dictating("Hello")
      if deletes {
        input.typeDelete()
      }
      let before = sent.all.count
      input.line = true
      let guess = input.words.buffer.text
      input.typeReplacing(0..<guess.utf16.count, with: "Hello world")
      change("Hello", to: "Hello, world.", in: input)
      #expect(!input.typed.drafts)
      input.dictating(false)
      input.dictating(true)
      input.type("Bye")
      #expect(input.typed.waiting == "Bye")
      #expect(sent.all.count == before)
    }
  }

  @Test("words dictated on over a paused picture go once it is back as iOS last gave them, leaving what went before")
  func throughPause() throws {
    let (input, sent) = dictating("Hello")
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<5, with: "Hello there")
    change("Hello there", to: "Hallo, they are", in: input)
    let before = sent.all.count
    input.draw(.studio(.controlling))
    #expect(try sent.all.dropFirst(before) == [text(", they are")])
  }

  @Test("words let go over a paused picture leave the space before the next one in")
  func discardedOverPause() throws {
    let (input, sent) = dictating("Hello")
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<5, with: "Hello there")
    input.discardAhead()
    let before = sent.all.count
    input.draw(.studio(.controlling))
    input.typeReplacing(0..<11, with: "Hello there again")
    #expect(try sent.all.dropFirst(before) == [text(" again")])
  }

  @Test("what is said over a pause the Mac's focus moves in is kept apart as one text, with what iOS adds to it after")
  func focusMovedOverPause() throws {
    let (input, sent) = dictating("Send it to")
    focus(on: .text, turn: 1, in: input)
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<10, with: "Send it to Anna")
    focus(on: .text, turn: 2, in: input)
    input.typeReplacing(0..<15, with: "Send it to Anna now")
    let before = sent.all.count
    input.draw(.studio(.controlling))
    #expect(input.typed.attempts.map(\.text) == ["Send it to Anna now"])
    change("Send it to Anna now", to: "Send it to Anna now please.", in: input)
    #expect(sent.all.count == before)
    #expect(input.typed.attempts.map(\.text) == ["Send it to Anna now please."])
  }

  @Test("words kept apart after a pause, as dots where the field has no name, never go as iOS adds to them")
  func keptApartAfterPause() {
    let (input, sent) = dictating("Hello", typesLate: false)
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<5, with: "Hello there")
    let before = sent.all.count
    input.draw(.studio(.controlling))
    let dots = String(repeating: "•", count: 11)
    #expect(input.typed.attempts == [.init(text: "Hello there", returned: false, shown: dots)])
    change("Hello there", to: "Hello, there you are", in: input)
    #expect(sent.all.count == before)
    #expect(input.typed.attempts.map(\.text) == ["Hello there you are"])
  }

  @Test("a phrase that goes whole a second after it was said still joins what a pause kept apart of the same words")
  func phraseJoinsKept() async throws {
    let (input, sent) = dictating("Hello", typesLate: false)
    focus(on: .notText, turn: 1, in: input)
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<5, with: "Hello there")
    let before = sent.all.count
    input.draw(.studio(.controlling))
    input.typeReplacing(0..<11, with: "Hello there you are")
    try await rest(input, for: DictatedText.phrase)
    #expect(sent.all.count == before)
    #expect(input.typed.attempts.map(\.text) == ["Hello there you are"])
  }

  @Test("what is said of a sentence more than a second after a pause kept its start apart goes to the Mac, no more")
  func saidLater() throws {
    let (input, sent) = dictating("Hello", typesLate: false)
    focus(on: .text, turn: 1, in: input)
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<5, with: "Hello there")
    let before = sent.all.count
    input.draw(.studio(.controlling))
    clock.advance(by: HeldText.restWithin)
    input.typeReplacing(0..<11, with: "Hello there you are")
    #expect(try sent.all.dropFirst(before) == [text("you are")])
    #expect(input.typed.attempts.map(\.text) == ["Hello there"])
  }

  @Test("words dictated in Line wait on the line until Insert, as iOS last gave them")
  func lineWaits() throws {
    let (input, sent) = StageInput.controlling()
    input.line = true
    input.dictating(true)
    input.type("It costs two")
    change("It costs two", to: "It costs $2.", in: input)
    input.dictating(false)
    #expect(sent.all.isEmpty)
    input.sendTyped(returning: false)
    #expect(try sent.all == [text("It costs $2.")])
  }

  @Test("a line break said among the words is pressed as Return in its place once iOS types them, never for a guess")
  func lineBreakSaid() throws {
    let (input, sent) = dictating("Dear Ana")
    input.typeReplacing(0..<8, with: "Dear Ana\nhow are you")
    #expect(try sent.all == [text("Dear Ana")])
    change("Dear Ana\nhow are you", to: "Dear Anna,\nHow are you?", in: input)
    let pressed: [InputMessage] = try [.key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
    let fixed = try [text("Dear Ana")] + deletes(1) + [text("na,")]
    #expect(try sent.all == fixed + pressed + [text("How are you?")])
    #expect(input.typed.attempts.isEmpty)
  }

  @Test("a line break heard before the Mac's focus moved is never pressed after it, and all from it on is kept apart")
  func lineBreakBeforeMove() async throws {
    let (input, sent) = dictating("Dear Anna,")
    focus(on: .text, turn: 1, in: input)
    input.typeReplacing(0..<10, with: "Dear Anna,\nhow are")
    focus(on: .text, turn: 2, in: input)
    change("Dear Anna,\nhow are", to: "Dear Anna,\nHow are you?", in: input)
    input.type(" Bye.")
    #expect(input.typed.attempts.isEmpty)
    input.dictating(false)
    try await over(input)
    #expect(try sent.all == [text("Dear Anna,")])
    #expect(input.typed.attempts == [.init(text: "\nHow are you? Bye.", returned: false, reason: .refused)])
    #expect(!input.typed.drafts)
  }
}
