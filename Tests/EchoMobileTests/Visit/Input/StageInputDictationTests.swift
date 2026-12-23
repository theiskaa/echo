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
  private func rest(_ input: StageInput) async throws {
    let settles = try #require(input.dictationSettles)
    await clock.until(asleep: DictatedText.settling)
    clock.advance(by: DictatedText.settling)
    await settles.value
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
    #expect(input.buffer.text.isEmpty)
  }

  @Test("once the Mac's focus moved, a change to what went there is left out, and the words after it go")
  func focusMoved() async throws {
    let (input, sent) = dictating("Hello word")
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    change("Hello word", to: "Hello world", in: input)
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
    try await rest(input)
    #expect(try sent.all == [text("Hello word")])
    change("Hello world", to: "Hello, world. Bye", in: input)
    #expect(try sent.all == [text("Hello word"), text(" Bye")])
  }

  @Test("what was dictated before a new session is left as it is, and the words after it go")
  func newSession() throws {
    let (input, sent) = dictating("Hello word")
    input.focusStartsOver()
    change("Hello word", to: "Hello world. Bye", in: input)
    #expect(try sent.all == [text("Hello word"), text(" Bye")])
  }

  @Test("words dictated on over a paused picture go once it is back as iOS last gave them, leaving what went before")
  func throughPause() throws {
    let (input, sent) = dictating("Hello")
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<5, with: "Hello there")
    change("Hello there", to: "Hallo, they are", in: input)
    let before = sent.all.count
    input.draw(.studio(.controlling))
    #expect(try sent.all.dropFirst(before) == [text(" they are")])
  }

  @Test("words kept apart after a pause, as dots where the field has no name, never go as iOS changes them")
  func keptApartAfterPause() throws {
    let (input, sent) = dictating("Hello", typesLate: false)
    input.draw(.studio(.controlling) { .reconnecting($0) })
    input.typeReplacing(0..<5, with: "Hello there")
    let before = sent.all.count
    input.draw(.studio(.controlling))
    let dots = String(repeating: "•", count: 11)
    #expect(input.typed.attempts == [.init(text: "Hello there", returned: false, shown: dots)])
    change("Hello there", to: "Hello, there you are", in: input)
    #expect(try sent.all.dropFirst(before) == [text(" you are")])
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
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 1))
    input.typeReplacing(0..<10, with: "Dear Anna,\nhow are")
    input.fieldHeard(Focus(window: nil, caret: nil, field: .text, turn: 2))
    change("Dear Anna,\nhow are", to: "Dear Anna,\nHow are you?", in: input)
    #expect(input.typed.attempts.isEmpty)
    input.dictating(false)
    try await rest(input)
    #expect(try sent.all == [text("Dear Anna,")])
    #expect(input.typed.attempts == [.init(text: "\nHow are you?", returned: false, reason: .refused)])
    #expect(!input.typed.drafts)
  }
}
