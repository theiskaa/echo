import EchoFront
import EchoLink
import EchoWire
import Testing

@testable import EchoMobile

@MainActor
struct MobileClipboardTests {
  // A clipboard under test: what is on it, its change count, whether it is private, and how often it was read.
  private final class Board {
    var text: String? = "copied here"
    var count = 1
    var isPrivate = false
    var reads = 0
  }

  @Test("what was copied here is read inside the paste and handed on once")
  func readInsidePaste() {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    #expect(input.copiedForPaste() == nil)
    #expect(board.reads == 0)
    clipboard.pasting()
    #expect(board.reads == 1)
    let copied = ClipboardText("copied here")
      .map(ClipboardCopy.text)
    #expect(input.copiedForPaste() == copied)
    #expect(input.copiedForPaste() == nil)
  }

  @Test("a copy marked private is never read")
  func privateNeverRead() {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    board.isPrivate = true
    clipboard.pasting()
    #expect(board.reads == 0)
    #expect(input.copiedForPaste() == nil)
  }

  @Test("the same copy isn't read twice for one input, nor what that input's Mac copy put here")
  func sameCopyOnce() throws {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    clipboard.pasting()
    _ = input.copiedForPaste()
    clipboard.pasting()
    #expect(board.reads == 1)
    input.writeText(try #require(ClipboardText("from the Mac")))
    #expect(board.text == "from the Mac")
    clipboard.pasting()
    #expect(board.reads == 1)
    #expect(input.copiedForPaste() == nil)
  }

  @Test("a copy one visit sent goes again with the next visit's first ⌘V, as each input reads afresh")
  func eachInputReadsAfresh() {
    let (clipboard, board) = made()
    let first = clipboard.reader()
    clipboard.pasting()
    #expect(first.copiedForPaste() != nil)
    let next = clipboard.reader()
    clipboard.pasting()
    #expect(board.reads == 2)
    #expect(next.copiedForPaste() != nil)
  }

  private func made() -> (MobileClipboard, Board) {
    let board = Board()
    let pasteboard = Pasteboard(
      changeCount: { board.count },
      isPrivate: { board.isPrivate },
      text: {
        board.reads += 1
        return board.text
      },
      put: { text in
        board.text = text
        board.count += 1
      }
    )
    return (MobileClipboard(pasteboard), board)
  }
}
