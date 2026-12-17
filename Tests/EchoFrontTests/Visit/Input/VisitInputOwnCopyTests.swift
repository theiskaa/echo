import EchoLink
import EchoTestSupport
import EchoViewer
import EchoWire
import Foundation
import Testing

@testable import EchoFront

/// A ⌘V carrying a copy of its own, read as the person pasted, and the input held behind a paste: each copy goes with
/// its own ⌘V alone.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitInputOwnCopyTests {
  private static let file = ClipboardCopy.files([URL(filePath: "/tmp/a.pdf")])

  // A copy of a ⌘V's own that its app is still handing over, until the test hands it.
  private static func coming() -> (HeldCopy, AsyncStream<PasteCopy>.Continuation) {
    let (copies, hand) = AsyncStream<PasteCopy>.makeStream()
    let held = HeldCopy {
      for await copy in copies {
        return copy
      }
      return PasteCopy(.unusable(.notReady))
    }
    return (held, hand)
  }

  @Test("a ⌘V with its own copy goes with that copy alone, once its app handed it over and the pastes before it ended")
  func ownCopyInTurn() async throws {
    let recorder = Recorder<InputMessage>()
    let pasted = Recorder<ClipboardCopy>()
    let clipboard = FakeClipboard()
    let input = VisitInput(
      clipboard: clipboard.seam,
      pasting: { copy in pasted.record(copy.copy) },
      send: { recorder.record($0) }
    )
    clipboard.copy(Self.file)
    let paste = try #require(Key(code: 9, down: true, modifiers: .command))
    let letter = InputMessage.key(try #require(Key(code: 0, down: true, modifiers: [])))
    input.paste(paste)
    let (own, hand) = Self.coming()
    input.paste(paste, copy: own)
    input.input(letter)
    await eventually { pasted.all.count == 1 }
    #expect(recorder.all.isEmpty)
    let picture = ClipboardCopy.picture(Data([2]))
    hand.yield(PasteCopy(picture))
    input.pasteEnded(1, .landed(FileLanding(outcome: .onClipboard, name: "a.pdf")))
    await eventually { pasted.all.count == 2 }
    #expect(pasted.all == [Self.file, picture])
    #expect(recorder.all == [letter])
    hand.finish()
  }
}
