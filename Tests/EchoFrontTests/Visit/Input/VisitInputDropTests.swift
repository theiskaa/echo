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

  @Test("files whose transfer a let go dropped go again only once their end says they didn't paste, never before")
  func droppedFilesGoAgainByTheirEnd() async throws {
    let clipboard = FakeClipboard()
    let pasting = Pasting(on: clipboard)
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    pasting.input.paste(paste)
    await eventually { pasting.pasted.all.count == 1 }
    pasting.input.input(.letGo(LetGo()))
    pasting.input.paste(paste)
    await eventually { pasting.sent.all.count == 2 }
    #expect(pasting.sent.all == [.letGo(LetGo()), .key(paste)])
    pasting.input.pasteEnded(1, .cut)
    pasting.input.paste(paste)
    await eventually { pasting.pasted.all.count == 2 }
    pasting.input.pasteEnded(3, Self.onClipboard)
    pasting.input.paste(paste)
    await eventually { pasting.sent.all.count == 3 }
    #expect(pasting.pasted.all.count == 2)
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
