import CoreGraphics
import EchoFront
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct StageInputDestinationTests {
  private let picture = CGSize(width: 100, height: 100)

  private func text(_ text: String) throws -> InputMessage {
    .text(try #require(TypedText(text)))
  }

  private func focus(_ turn: UInt8, _ field: Focus.Field = .text) -> Focus {
    Focus(window: nil, caret: nil, field: field, turn: turn)
  }

  // Input controlling Studio, its focus in field A, with `words` dictated and waiting in the strip.
  private func drafted(_ words: String = "deploy now") -> (StageInput, Recorder<InputMessage>) {
    let (input, sent) = StageInput.controlling()
    input.fieldHeard(focus(1))
    input.dictating(true)
    input.type(words)
    input.dictating(false)
    return (input, sent)
  }

  @Test("words typed in a field the focus never left go once on Send, with no note")
  func stableField() throws {
    let (input, sent) = drafted()
    input.fieldHeard(focus(1))
    #expect(input.typed.note == nil)
    input.sendTyped(returning: true)
    #expect(
      try sent.all == [text("deploy now"), .key(KeyCode.returnKey, true), .key(KeyCode.returnKey, false)]
    )
    #expect(input.typed.waiting.isEmpty)
  }

  @Test("focus moving from field A to B keeps the words from going by themselves, and Insert becomes Insert Here")
  func fieldChanged() throws {
    let (input, sent) = drafted()
    input.fieldHeard(focus(2))
    #expect(input.typed.note == .moved)
    input.type("x")
    #expect(sent.all.isEmpty)
    #expect(input.typed.waiting == "deploy nowx")
    let strip = KeyRowPresenter.strip(input.typed, mac: "Studio", sending: true, offersLine: true)
    #expect(strip?.send == "Insert Here")
    #expect(strip?.note == "Where this goes on Studio may have changed. Check before you send it.")
    input.sendTyped(returning: false)
    #expect(try sent.all == [text("deploy nowx")])
    #expect(input.typed.note == nil)
  }

  @Test("the keyboard's Return never inserts words whose field the focus left, and leaves them as they were")
  func returnAfterMove() {
    let (input, sent) = drafted()
    input.fieldHeard(focus(2))
    input.type("\n")
    #expect(sent.all.isEmpty)
    #expect(input.typed.waiting == "deploy now")
  }

  @Test("focus going to something its app won't name and back to A still counts as moved")
  func unknownAndBack() {
    let (input, _) = drafted()
    input.fieldHeard(focus(1, .unknown))
    input.fieldHeard(focus(1))
    #expect(input.typed.note == .moved)
  }

  @Test("a click on the picture ahead of the Mac's report counts as moved")
  func clickAheadOfReport() {
    let (input, _) = drafted()
    _ = input.clickBegins(at: CGPoint(x: 10, y: 10), in: picture, by: .touch)
    #expect(input.typed.note == .moved)
  }

  @Test("a key of the row and a paste count as moved, as a hardware keyboard's do, and a modifier doesn't")
  func rowKeys() {
    let ways: [(act: (StageInput) -> Void, note: HeldText.Note?)] = [
      ({ $0.tapRow(.tab) }, .moved),
      ({ $0.tapRow(.left) }, .moved),
      ({ $0.pasteMacCopy() }, .moved),
      ({ $0.tapRow(.shift) }, nil),
    ]
    for (act, note) in ways {
      let (input, _) = drafted()
      act(input)
      #expect(input.typed.note == note)
    }
  }

  @Test("a new session whose first report has the same turn counts as moved")
  func reconnectSameTurn() {
    let (input, _) = drafted()
    input.focusStartsOver()
    input.fieldHeard(focus(1))
    #expect(input.typed.note == .moved)
  }

  @Test("control stopping counts as moved")
  func lostControl() {
    let (input, _) = drafted()
    input.letGo()
    #expect(input.typed.note == .moved)
  }

  @Test("in a password field the words are hidden, Send sends nothing, and they come back after it")
  func passwordField() throws {
    let (input, sent) = drafted("my notes")
    input.fieldHeard(focus(2, .secret))
    #expect(!input.typed.sends)
    input.sendTyped(returning: true)
    #expect(sent.all.isEmpty)
    let strip = KeyRowPresenter.strip(input.typed, mac: "Studio", sending: true, offersLine: true)
    #expect(strip?.waiting.isEmpty == true)
    #expect(strip?.canSend == false)
    #expect(strip?.note == "Your typing is hidden while Studio asks for a password, and won't go there.")
    input.fieldHeard(focus(3))
    #expect(KeyRowPresenter.strip(input.typed, mac: "Studio", sending: true, offersLine: true)?.waiting == "my notes")
  }

  @Test("a word being chosen as focus moves to a password field is kept apart, and the password after it goes alone")
  func passwordDetachesComposition() throws {
    let (input, sent) = StageInput.controlling()
    input.fieldHeard(focus(1))
    input.compose("にほん", selected: 3..<3)
    input.fieldHeard(focus(2, .secret))
    input.type("hunter2")
    #expect(try sent.all == [text("hunter2")])
    input.fieldHeard(focus(3))
    #expect(input.typed.attempts == [.init(text: "にほん", returned: false)])
    #expect(!input.typed.drafts)
  }

  @Test("a word being chosen alone when focus moves is kept apart once chosen, and what is typed next goes")
  func compositionAfterMove() throws {
    let (input, sent) = StageInput.controlling()
    input.fieldHeard(focus(1))
    input.compose("にほん", selected: 3..<3)
    input.fieldHeard(focus(2))
    input.commitComposing()
    #expect(sent.all.isEmpty)
    #expect(input.typed.attempts == [.init(text: "にほん", returned: false)])
    #expect(!input.typed.drafts)
    input.type("a")
    #expect(try sent.all == [text("a")])
  }

  @Test("dictation that still gives words after control stopped is dropped until it ends")
  func lateDictationDropped() {
    let (input, _) = StageInput.controlling()
    input.dictating(true)
    input.letGo()
    input.type("late words")
    input.typeReplacing(0..<0, with: "more")
    #expect(input.typed.waiting.isEmpty)
    input.dictating(false)
    input.dictating(true)
    input.type("new words")
    #expect(input.typed.waiting == "new words")
  }

  @Test("after a row Paste, the keyboard fixing a word typed before it deletes nothing on the Mac")
  func fixAfterPaste() throws {
    let (input, sent) = StageInput.controlling()
    input.type("cat")
    input.pasteMacCopy()
    let before = sent.all.count
    input.typeReplacing(0..<3, with: "Cat")
    let delete = try InputMessage.key(KeyCode.delete, true)
    let after = sent.all.dropFirst(before)
    #expect(!after.contains(delete))
  }
}
