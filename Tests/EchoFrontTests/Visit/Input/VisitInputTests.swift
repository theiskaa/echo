import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct VisitInputTests {
  private static let onClipboard = FileEnd.landed(FileLanding(outcome: .onClipboard, name: "a.pdf"))
  private static let file = ClipboardCopy.files([URL(filePath: "/tmp/a.pdf")])

  @Test("a paste sends what was copied here before its ⌘V, and input that came meanwhile after it, in order")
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
    await eventually { recorder.all.count == 3 }
    #expect(recorder.all == [.clipboard(text), .key(paste), .key(up)])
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

  @Test("each paste of text read here sends that text, then its own ⌘V, whatever comes after")
  func pasteText() throws {
    let recorder = Recorder<InputMessage>()
    let input = VisitInput(clipboard: FakeClipboard().seam) { recorder.record($0) }
    let a = try #require(ClipboardText("A"))
    let down = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(a, with: down)
    input.paste(nil, with: down)
    #expect(recorder.all == [.clipboard(a), .key(down), .key(down)])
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

  @Test("a paste of files holds its ⌘V and the input behind it until they are on the other Mac's clipboard")
  func pasteFiles() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let (steps, step) = AsyncStream<PasteHold.Step>.makeStream()
    let clipboard = FakeClipboard()
    let input = VisitInput(
      clipboard: clipboard.seam,
      pasting: { copy in
        pasted.record(copy)
        for await next in steps {
          return next
        }
        return .missed
      },
      send: { recorder.record($0) }
    )
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { pasted.all.count == 1 }
    #expect(pasted.all == [Self.file])
    #expect(recorder.all.isEmpty)
    step.yield(.paste)
    await eventually { recorder.all.count == 2 }
    #expect(recorder.all == [.key(paste), .key(up)])
  }

  @Test("a held key's repeat that comes while a paste of files waits is dropped, never sent after it in a burst")
  func repeatWhilePasteWaits() async throws {
    let recorder = Recorder<InputMessage>()
    let repeats = Recorder<Key>()
    let (steps, step) = AsyncStream<PasteHold.Step>.makeStream()
    let clipboard = FakeClipboard()
    let input = VisitInput(
      clipboard: clipboard.seam,
      pasting: { _ in
        for await next in steps {
          return next
        }
        return .missed
      },
      sendRepeat: { repeats.record($0) },
      send: { recorder.record($0) }
    )
    let held = try #require(Key(code: 4, down: true, modifiers: []))
    input.repeated(held)
    #expect(repeats.all == [held])
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    for _ in 1...3 {
      input.repeated(held)
    }
    step.yield(.paste)
    await eventually { recorder.all == [.key(paste)] }
    #expect(repeats.all == [held])
  }

  // An input on `clipboard` whose pastes of files or a picture all end as `step`, counting them.
  private func input(
    on clipboard: FakeClipboard,
    ending step: PasteHold.Step,
    _ recorder: Recorder<InputMessage>,
    _ pasted: Recorder<ClipboardCopy>,
    holding held: Modifiers = .command
  ) -> VisitInput {
    VisitInput(
      clipboard: clipboard.seam,
      pasting: { copy in
        pasted.record(copy)
        return step
      },
      held: { held },
      send: { recorder.record($0) }
    )
  }

  @Test("a late paste lets its V go with the modifiers held now, so a ⌘ let go meanwhile is let go there too")
  func lateUpLetsGo() async throws {
    let up = try await lateUp(holding: [])
    #expect(up == .key(try #require(Key(code: 9, down: false, modifiers: []))))
  }

  @Test("a late paste never lets its V go with Fn held, which would stick on the other Mac")
  func lateUpWithoutFn() async throws {
    let up = try await lateUp(holding: [.command, .function])
    #expect(up == .key(try #require(Key(code: 9, down: false, modifiers: .command))))
  }

  // The last message a ⌘V sends as its late paste lands, with `held` held by then.
  private func lateUp(holding held: Modifiers) async throws -> InputMessage? {
    let recorder = Recorder<InputMessage>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, ending: .late, recorder, Recorder<ClipboardCopy>(), holding: held)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 1 }
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 2 }
    #expect(input.latePasteEnded(Self.onClipboard))
    return recorder.all.last
  }

  @Test("a ⌘V pressed while a late paste goes waits for it, the input after it going on, and goes once as it lands")
  func pressedWhileLate() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, ending: .late, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 1 }
    input.paste(paste)
    input.input(.key(up))
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 3 }
    #expect(recorder.all == [.key(up), .key(up), .key(up)])
    #expect(input.latePasteEnded(Self.onClipboard))
    #expect(!input.latePasteEnded(Self.onClipboard))
    #expect(recorder.all == [.key(up), .key(up), .key(up), .key(paste), .key(up)])
    #expect(pasted.all.count == 1)
  }

  @Test("a let go drops the ⌘V waiting for a late paste, so nothing is pasted when it lands")
  func letGoWhileLate() async throws {
    let recorder = Recorder<InputMessage>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, ending: .late, recorder, Recorder<ClipboardCopy>())
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 1 }
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 2 }
    input.input(.letGo(LetGo()))
    #expect(!input.latePasteEnded(Self.onClipboard))
    #expect(recorder.all == [.key(up), .key(up), .letGo(LetGo())])
  }

  @Test("a press, a key or a letter typed while a late paste goes drops the ⌘V waiting for it; a modifier doesn't")
  func movedOnWhileLate() async throws {
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    let command = try #require(Key(code: 55, down: true, modifiers: .command))
    let typed = try #require(Key(code: 0, down: true, modifiers: []))
    let press = try #require(Click(button: 1, down: true, count: 1, x: 10, y: 10))
    let letter = try #require(TypedText("w"))
    let messages = [
      (InputMessage.key(command), true), (.key(typed), false), (.click(press), false), (.text(letter), false),
    ]
    for (after, pastes) in messages {
      let recorder = Recorder<InputMessage>()
      let clipboard = FakeClipboard()
      let input = input(on: clipboard, ending: .late, recorder, Recorder<ClipboardCopy>())
      clipboard.copy(Self.file)
      input.paste(paste)
      input.input(.key(up))
      await eventually { recorder.all.count == 1 }
      input.paste(paste)
      input.input(.key(up))
      await eventually { recorder.all.count == 2 }
      input.input(after)
      #expect(input.latePasteEnded(Self.onClipboard) == pastes)
    }
  }

  @Test("a newer copy pasted while a late paste goes drops the ⌘V waiting for it, which would paste the copy before")
  func newerCopyWhileLate() async throws {
    let recorder = Recorder<InputMessage>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, ending: .late, recorder, Recorder<ClipboardCopy>())
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 1 }
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 2 }
    let after = try #require(ClipboardText("after"))
    clipboard.copy(.text(after))
    input.paste(paste)
    await eventually { recorder.all.count == 4 }
    #expect(!input.latePasteEnded(Self.onClipboard))
    #expect(recorder.all == [.key(up), .key(up), .clipboard(after), .key(paste)])
  }

  @Test("files that never landed hold back their ⌘V and its up, and go again with the next ⌘V once told to")
  func pasteMissed() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, ending: .missed, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { pasted.all.count == 1 }
    input.again()
    input.paste(paste)
    await eventually { pasted.all.count == 2 }
    await settle()
    #expect(recorder.all.isEmpty)
  }

  @Test("a let go while a paste waits goes at once, and neither the ⌘V nor what came behind it follows")
  func letGoCutsPaste() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let (steps, step) = AsyncStream<PasteHold.Step>.makeStream()
    let clipboard = FakeClipboard()
    let input = VisitInput(
      clipboard: clipboard.seam,
      pasting: { copy in
        pasted.record(copy)
        for await next in steps {
          return next
        }
        return .missed
      },
      send: { recorder.record($0) }
    )
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.input(.key(up))
    await eventually { pasted.all.count == 1 }
    input.input(.letGo(LetGo()))
    #expect(recorder.all == [.letGo(LetGo())])
    step.yield(.paste)
    let text = try #require(ClipboardText("after"))
    clipboard.copy(.text(text))
    input.paste(paste)
    await eventually { recorder.all.count == 3 }
    #expect(recorder.all == [.letGo(LetGo()), .clipboard(text), .key(paste)])
  }

  @Test("a let go before a paste is read cuts it short: the clipboard isn't read")
  func letGoBeforeRead() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, ending: .paste, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    input.paste(paste)
    input.input(.letGo(LetGo()))
    input.paste(paste)
    await eventually { recorder.all.count == 2 }
    #expect(recorder.all == [.letGo(LetGo()), .key(paste)])
    #expect(pasted.all.count == 1)
  }

  @Test("another ⌘V pressed while a paste waits that runs late goes only as it lands, never pasting what was there")
  func pressedAgainWhileWaiting() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = input(on: clipboard, ending: .late, recorder, pasted)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let up = try #require(Key(code: 9, down: false, modifiers: .command))
    input.paste(paste)
    input.paste(paste)
    input.input(.key(up))
    await eventually { recorder.all.count == 1 }
    #expect(recorder.all == [.key(up)])
    #expect(input.latePasteEnded(Self.onClipboard))
    #expect(recorder.all == [.key(up), .key(paste), .key(up)])
  }
}
