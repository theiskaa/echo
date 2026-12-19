import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct VisitInputTests {
  static let onClipboard = FileEnd.landed(FileLanding(outcome: .onClipboard, name: "a.pdf"))
  static let file = ClipboardCopy.files([URL(filePath: "/tmp/a.pdf")])

  @Test("a paste sends what was copied here with its ⌘V as one, and input that came meanwhile after it, in order")
  func paste() async throws {
    let recorder = Recorder<InputMessage>()
    let clipboard = FakeClipboard(asks: true)
    let input = VisitInput(clipboard: clipboard.seam) { recorder.record($0) }
    let text = try #require(ClipboardText("copied here"))
    clipboard.copy(.text(text))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 2 }
    #expect(recorder.all == [.pasted(text, with: paste), .key(up)])
  }

  @Test("a paste of a new copy that can't go sends nothing, not its V down nor up, and the next paste is the Mac's own")
  func unusablePasteSendsNothing() async throws {
    let recorder = Recorder<InputMessage>()
    let clipboard = FakeClipboard(asks: true)
    let input = VisitInput(clipboard: clipboard.seam) { recorder.record($0) }
    clipboard.copy(.unusable(.marked))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    let other = try #require(Key(code: 0, down: true, modifiers: []))
    input.input(.key(other))
    await eventually { recorder.all.count == 1 }
    #expect(recorder.all == [.key(other)])
    input.paste(paste)
    await settle()
    input.input(.key(up))
    #expect(recorder.all == [.key(other), .key(paste), .key(up)])
  }

  @Test("a paste of a new copy that can't go says why, once, and a paste that goes says nothing")
  func unusablePasteSaysWhy() async throws {
    let recorder = Recorder<InputMessage>()
    let missed = Recorder<PasteMiss>()
    let clipboard = FakeClipboard(asks: true)
    let input = VisitInput(
      clipboard: clipboard.seam,
      missed: { missed.record($0) },
      send: { recorder.record($0) }
    )
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    clipboard.copy(.unusable(.tooLong))
    input.paste(paste)
    await eventually { missed.all.count == 1 }
    input.paste(paste)
    await eventually { recorder.all.count == 1 }
    #expect(missed.all == [.tooLong])
    #expect(recorder.all == [.key(paste)])
  }

  @Test("the other Mac's copy is written here only after a let go, and only if nothing was copied here since")
  func writesAfterLetGo() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    let first = try #require(ClipboardText("first"))
    let second = try #require(ClipboardText("second"))
    #expect(!input.write(first))
    input.input(.letGo(LetGo()))
    #expect(input.write(first))
    #expect(input.write(second))
    input.input(.letGo(LetGo()))
    clipboard.copy(.text(try #require(ClipboardText("newer here"))))
    #expect(!input.write(first))
    #expect(clipboard.written == [first, second])
  }

  @Test("on a phone holding the other Mac, its copy is written here with no let go, over a copy made here")
  func writesAsMade() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    let text = try #require(ClipboardText("copied on the Mac"))
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    clipboard.copy(.text(try #require(ClipboardText("copied here before"))))
    #expect(!input.write(text, asMade: true))
    input.hold(true)
    // Held with nothing sent yet, the Mac doesn't hold it: what comes answers the let go before.
    #expect(!input.write(text, asMade: true))
    input.input(.key(key))
    #expect(!input.write(text))
    #expect(input.write(text, asMade: true))
    #expect(clipboard.written == [text])
  }

  @Test("text from the Mac is never written while this device's clipboard can't be written, as while it is locked")
  func textNotWrittenWhileUnwritable() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    input.input(.letGo(LetGo()))
    clipboard.writable = false
    #expect(!input.write(try #require(ClipboardText("copied on the Mac"))))
    #expect(clipboard.written.isEmpty)
    clipboard.writable = true
    #expect(input.write(try #require(ClipboardText("copied on the Mac"))))
  }

  @Test("text from the Mac's let go that comes once the device holds it again never replaces a copy made here between")
  func lateLetGoTextKeepsNewerCopy() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    let key = try #require(Key(code: 1, down: true, modifiers: []))
    input.hold(true)
    input.input(.key(key))
    input.hold(false)
    clipboard.copy(.text(try #require(ClipboardText("copied here meanwhile"))))
    input.hold(true)
    #expect(!input.write(try #require(ClipboardText("copied on the Mac before")), asMade: true))
    #expect(clipboard.written.isEmpty)
  }

  @Test("a second let go with nothing between, as the visit is left, keeps a copy made here after the first")
  func secondLetGoKeepsNewerCopy() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    input.input(.letGo(LetGo()))
    clipboard.copy(.text(try #require(ClipboardText("newer here"))))
    input.input(.letGo(LetGo()))
    #expect(!input.write(try #require(ClipboardText("from the Mac"))))
    #expect(clipboard.written.isEmpty)
  }

  @Test("files from the other Mac are judged by the first of two let goes, as text is, so a copy between is kept")
  func filesJudgedByFirstLetGo() throws {
    let clipboard = FakeClipboard()
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    input.input(.letGo(LetGo()))
    let first = try #require(input.released)
    clipboard.copy(.text(try #require(ClipboardText("newer here"))))
    input.input(.letGo(LetGo()))
    #expect(input.released == first)
    #expect(input.write(.files([URL(filePath: "/tmp/a.pdf")]), since: first) { true } == .newerHere)
  }

  @Test("a picture that comes while the clipboard here can't be written is left off it, and says why")
  func pictureWhileAway() throws {
    let clipboard = FakeClipboard()
    clipboard.writable = false
    let input = VisitInput(clipboard: clipboard.seam) { _ in }
    input.input(.letGo(LetGo()))
    let since = try #require(input.released)
    var claimed = false
    let placing = input.write(.picture(Data([0x89, 0x50, 0x4E, 0x47])), since: since) {
      claimed = true
      return true
    }
    #expect(placing == .unavailable)
    #expect(!claimed)
    #expect(clipboard.placed.isEmpty)
  }

  @Test("each paste of text read here sends that text with its own ⌘V, as one, whatever comes after")
  func pasteText() throws {
    let recorder = Recorder<InputMessage>()
    let input = VisitInput(clipboard: FakeClipboard().seam) { recorder.record($0) }
    let a = try #require(ClipboardText("A"))
    let down = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(a, with: down)
    input.paste(nil, with: down)
    #expect(recorder.all == [.pasted(a, with: down), .key(down)])
  }

  @Test("arriving in the window sends a new copy only where macOS doesn't ask")
  func arrive() throws {
    let recorder = Recorder<InputMessage>()
    let (asks, allows) = (FakeClipboard(asks: true), FakeClipboard())
    let asking = VisitInput(clipboard: asks.seam) { recorder.record($0) }
    let allowed = VisitInput(clipboard: allows.seam) { recorder.record($0) }
    let text = try #require(ClipboardText("copied here"))
    asks.copy(.text(text))
    allows.copy(.text(text))
    asking.arrive()
    #expect(recorder.all.isEmpty)
    allowed.arrive()
    #expect(recorder.all == [.clipboard(text)])
  }

  // An input on `clipboard` that records what it sends and the copies of files or a picture it pastes.
  func input(
    on clipboard: FakeClipboard,
    _ recorder: Recorder<InputMessage>,
    _ pasted: Recorder<ClipboardCopy>,
    dropped: Recorder<Void> = Recorder()
  ) -> VisitInput {
    VisitInput(
      clipboard: clipboard.seam,
      pasting: { copy in pasted.record(copy.copy) },
      dropPastes: { dropped.record(()) },
      send: { recorder.record($0) }
    )
  }

  @Test("a paste of files goes as a transfer and sends no ⌘V, nor its up, while the input after it goes on at once")
  func pasteFiles() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    let letter = try #require(Key(code: 0, down: true, modifiers: []))
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    #expect(pasted.all == [Self.file])
    input.input(.key(up))
    input.input(.key(letter))
    #expect(recorder.all == [.key(letter)])
  }

  @Test("a held key's repeat that comes while a ⌘V's copy is read is dropped, never sent after it in a burst")
  func repeatWhilePasteIsRead() async throws {
    let recorder = Recorder<InputMessage>()
    let repeats = Recorder<Key>()
    let clipboard = FakeClipboard()
    let input = VisitInput(
      clipboard: clipboard.seam,
      sendRepeat: { repeats.record($0) },
      send: { recorder.record($0) }
    )
    let held = try #require(Key(code: 4, down: true, modifiers: []))
    let text = try #require(ClipboardText("copied here"))
    clipboard.copy(.text(text))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.input(.key(held))
    input.paste(paste)
    for _ in 1...3 {
      input.repeated(held)
    }
    await eventually { recorder.all.count == 2 }
    input.repeated(held)
    #expect(recorder.all == [.key(held), .pasted(text, with: paste)])
    #expect(repeats.all == [held])
  }

  @Test("a paste whose files didn't paste reads them again with the next ⌘V, unless they would only fail again")
  func pasteMissed() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.pasteEnded(1, .failed(.couldntWrite))
    input.paste(paste)
    await eventually { pasted.all.count == 2 }
    input.pasteEnded(2, .refused(.tooManyItems))
    input.paste(paste)
    await eventually { recorder.all.count == 1 }
    #expect(recorder.all == [.key(paste)])
    #expect(pasted.all.count == 2)
  }

  @Test("a let go drops the paste on its way, and the next ⌘V reads its copy again")
  func letGoCutsPaste() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let dropped = Recorder<Void>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted, dropped: dropped)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.input(.letGo(LetGo()))
    #expect(recorder.all == [.letGo(LetGo())])
    #expect(dropped.all.count == 1)
    input.pasteEnded(1, .failed(.cancelled))
    input.paste(paste)
    await eventually { pasted.all.count == 2 }
    #expect(pasted.all == [Self.file, Self.file])
  }

  @Test("a let go before a paste is read cuts it short: the clipboard isn't read")
  func letGoBeforeRead() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    input.input(.letGo(LetGo()))
    await settle()
    #expect(pasted.all.isEmpty)
    #expect(recorder.all == [.letGo(LetGo())])
  }

  @Test("a ⌘V with nothing new pressed while files are on their way goes at once, pasting what the other Mac holds")
  func unchangedWhileFilesGo() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    input.paste(paste)
    await eventually { recorder.all.count == 1 }
    #expect(recorder.all == [.key(paste)])
    #expect(pasted.all == [Self.file])
  }

  @Test("control stopping after a paste sent since the last let go lets go, so the other Mac pastes none of it")
  func controlStoppedLetsGo() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let dropped = Recorder<Void>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted, dropped: dropped)
    input.hold(true)
    #expect(input.hold(false))
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    #expect(input.controlStopped())
    #expect(dropped.all.count == 1)
    #expect(recorder.all == [.letGo(LetGo()), .letGo(LetGo())])
    #expect(!input.controlStopped())
    #expect(recorder.all.count == 2)
  }

  @Test("control stopping while this device holds the Mac leaves the let go to its hold, and sends none of its own")
  func controlStoppedWhileHolding() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    input.hold(true)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    #expect(!input.controlStopped())
    #expect(recorder.all.isEmpty)
    #expect(input.hold(false))
    #expect(recorder.all == [.letGo(LetGo())])
  }

  @Test("a V whose paste sent nothing is no longer waited for once its pastes are dropped, so a later V up goes")
  func unsentForgottenOnDrop() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.controlStopped()
    input.input(.key(paste))
    input.input(.key(up))
    #expect(recorder.all == [.letGo(LetGo()), .key(paste), .key(up)])
  }

  @Test("files pasted after others go once those end, and stay read once they land, so an unchanged ⌘V sends no files")
  func laterFilesStayRead() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    clipboard.copy(.files([URL(filePath: "/tmp/b.pdf")]))
    input.paste(paste)
    input.pasteEnded(1, Self.onClipboard)
    await eventually { pasted.all.count == 2 }
    input.pasteEnded(2, Self.onClipboard)
    input.paste(paste)
    await eventually { recorder.all.count == 1 }
    #expect(recorder.all == [.key(paste)])
    #expect(pasted.all.count == 2)
  }

  @Test("text pasted after a let go waits for the end of the files the let go dropped, then goes once")
  func textAfterLetGoWaitsForDroppedFiles() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.input(.letGo(LetGo()))
    let text = try #require(ClipboardText("newer"))
    clipboard.copy(.text(text))
    input.paste(paste)
    await settle()
    #expect(recorder.all == [.letGo(LetGo())])
    input.pasteEnded(1, .failed(.cancelled))
    await eventually { recorder.all.count == 2 }
    input.paste(paste)
    await eventually { recorder.all.count == 3 }
    #expect(recorder.all == [.letGo(LetGo()), .pasted(text, with: paste), .key(paste)])
  }

  @Test("files the other Mac never answered for aren't sent again by an unchanged ⌘V, and text pasted after waits")
  func unansweredFilesStayRead() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.pasteEnded(1, .unanswered)
    input.paste(paste)
    await eventually { recorder.all.count == 1 }
    #expect(recorder.all == [.key(paste)])
    clipboard.copy(.files([URL(filePath: "/tmp/b.pdf")]))
    input.paste(paste)
    await eventually { pasted.all.count == 2 }
    let text = try #require(ClipboardText("newer"))
    clipboard.copy(.text(text))
    input.paste(paste)
    await settle()
    #expect(recorder.all == [.key(paste)])
    input.pasteEnded(3, .unanswered)
    input.paste(paste)
    await eventually { recorder.all.count == 4 }
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    #expect(recorder.all == [.key(paste), .pasted(text, with: paste), .key(up), .key(paste)])
  }
}
