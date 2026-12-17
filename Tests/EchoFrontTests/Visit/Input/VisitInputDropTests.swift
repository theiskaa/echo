import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// Pastes dropped as control is let go or stops: what is given back to the clipboard, what is let go of, and what never
/// goes.
@MainActor
struct VisitInputDropTests {
  private static let onClipboard = FileEnd.landed(FileLanding(outcome: .onClipboard, name: "a.pdf"))
  private static let file = ClipboardCopy.files([URL(filePath: "/tmp/a.pdf")])

  // An input counting what it sent, the copies it pasted and the times it dropped their transfers.
  @MainActor
  private struct Pasting {
    let input: VisitInput
    let sent = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let dropped = Recorder<Void>()

    init(on clipboard: FakeClipboard) {
      let (sent, pasted, dropped) = (sent, pasted, dropped)
      input = VisitInput(
        clipboard: clipboard.seam,
        pasting: { copy in pasted.record(copy.copy) },
        dropPastes: { dropped.record(()) },
        send: { sent.record($0) }
      )
    }
  }

  @Test("a ⌘V after a let go waits for the files it dropped to end, then sends them again only if they didn't paste")
  func droppedFilesGoAgainByTheirEnd() async throws {
    let clipboard = FakeClipboard()
    let pasting = Pasting(on: clipboard)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let move = InputMessage.pointer(try #require(Pointer(x: 10, y: 10, buttons: [])))
    pasting.input.paste(paste)
    await eventually { pasting.pasted.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(paste)
    pasting.input.input(move)
    await settle()
    #expect(pasting.sent.all == [.letGo(LetGo())])
    pasting.input.pasteEnded(1, .cut)
    await eventually { pasting.pasted.all.count == 2 }
    #expect(pasting.sent.all == [.letGo(LetGo()), move])
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(paste)
    pasting.input.pasteEnded(2, Self.onClipboard)
    await eventually { pasting.sent.all.count == 4 }
    #expect(pasting.sent.all == [.letGo(LetGo()), move, .letGo(LetGo()), .key(paste)])
    #expect(pasting.pasted.all.count == 2)
  }

  @Test("as the device stops holding the Mac with files on their way, keys held come up and the let go waits for them")
  func letGoWaitsForFilesOnTheirWay() async throws {
    for back in [false, true] {
      let clipboard = FakeClipboard()
      let pasting = Pasting(on: clipboard)
      let a = try #require(Key(code: 0, down: true, modifiers: []))
      let up = try #require(Key(code: 0, down: false, modifiers: []))
      let paste = try #require(Key(code: 9, down: true, modifiers: .command))
      pasting.input.hold(true)
      pasting.input.input(.key(a))
      clipboard.copy(Self.file)
      pasting.input.paste(paste)
      await eventually { pasting.pasted.all.count == 1 }
      #expect(!pasting.input.hold(false))
      if back {
        pasting.input.hold(true)
      }
      #expect(pasting.sent.all == [.key(a), .key(up)], "back: \(back)")
      #expect(pasting.dropped.all.isEmpty, "back: \(back)")
      pasting.input.pasteEnded(1, Self.onClipboard)
      let after: [InputMessage] = back ? [] : [.letGo(LetGo())]
      #expect(pasting.sent.all == [.key(a), .key(up)] + after, "back: \(back)")
    }
  }

  @Test("a let go lets go of a copy read for a ⌘V still waiting its turn, and gives it back to the clipboard")
  func letGoLetsWaitingCopyGo() async throws {
    let clipboard = FakeClipboard()
    let pasting = Pasting(on: clipboard)
    let text = try #require(ClipboardText("first"))
    let done = Recorder<Void>()
    let taking = Recorder<Void>()
    let (own, hand) = AsyncStream<Void>.makeStream()
    let held = HeldCopy(number: 0) {
      taking.record(())
      for await _ in own {
        break
      }
      return PasteCopy(.text(text)) { done.record(()) }
    }
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    pasting.input.paste(paste, copy: held)
    clipboard.copy(Self.file)
    pasting.input.paste(paste)
    await eventually { taking.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    hand.yield()
    await eventually { done.all.count == 1 }
    #expect(pasting.sent.all == [.letGo(LetGo())])
    #expect(pasting.pasted.all.isEmpty)
    hand.finish()
  }
}
