import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

extension VisitInputTests {
  @Test(
    "text pasted while files are on their way waits for them to end, with its V's up as it came, while the input after it goes on"
  )
  func textWaitsForFiles() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: []))
    let letter = try #require(Key(code: 0, down: true, modifiers: []))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.input(.key(up))
    let text = try #require(ClipboardText("newer"))
    clipboard.copy(.text(text))
    input.paste(paste)
    await settle()
    input.input(.key(up))
    input.input(.key(letter))
    #expect(recorder.all == [.key(letter)])
    input.pasteEnded(1, Self.onClipboard)
    #expect(recorder.all == [.key(letter), .pasted(text, with: paste), .key(up)])
  }

  @Test("files pasted behind text that waits for others go only once that text was sent")
  func filesWaitBehindText() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    let text = try #require(ClipboardText("between"))
    clipboard.copy(.text(text))
    input.paste(paste)
    await settle()
    let later = ClipboardCopy.files([URL(filePath: "/tmp/b.pdf")])
    clipboard.copy(later)
    input.paste(paste)
    await settle()
    #expect(pasted.all == [Self.file])
    #expect(recorder.all.isEmpty)
    input.pasteEnded(1, Self.onClipboard)
    await eventually { pasted.all.count == 2 }
    #expect(recorder.all == [.pasted(text, with: paste), .key(up)])
    #expect(pasted.all == [Self.file, later])
  }

  @Test("a ⌘V with nothing new pressed behind text that waits for files goes after that text, never before it")
  func unchangedWaitsBehindText() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    let text = try #require(ClipboardText("between"))
    clipboard.copy(.text(text))
    input.paste(paste)
    input.paste(paste)
    await settle()
    #expect(recorder.all.isEmpty)
    input.pasteEnded(1, Self.onClipboard)
    #expect(recorder.all == [.pasted(text, with: paste), .key(up), .key(paste), .key(up)])
  }

  @Test("after a let go the next ⌘V reads afresh, so text pasted before goes again")
  func letGoRereadsText() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let text = try #require(ClipboardText("copied here"))
    clipboard.copy(.text(text))
    input.paste(paste)
    await eventually { recorder.all.count == 1 }
    input.input(.letGo(LetGo()))
    input.paste(paste)
    await eventually { recorder.all.count == 3 }
    #expect(recorder.all == [.pasted(text, with: paste), .letGo(LetGo()), .pasted(text, with: paste)])
  }

  @Test("files whose landing is heard after a let go stay read, so an unchanged ⌘V doesn't send them again")
  func landedAfterLetGoStaysRead() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.input(.letGo(LetGo()))
    input.pasteEnded(1, Self.onClipboard)
    input.paste(paste)
    await eventually { recorder.all.count == 2 }
    #expect(recorder.all == [.letGo(LetGo()), .key(paste)])
    #expect(pasted.all == [Self.file])
  }

  @Test("a V whose down went comes up, though a paste of files pressed over it sent nothing")
  func heldVComesUp() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, recorder, pasted)
    let held = try #require(Key(code: 9, down: true, modifiers: []))
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.input(.key(held))
    clipboard.copy(Self.file)
    input.paste(paste)
    await eventually { pasted.all.count == 1 }
    input.input(.key(up))
    #expect(recorder.all == [.key(held), .key(up)])
  }
}
