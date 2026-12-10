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
    #expect(clipboard.copied() == nil)
    #expect(board.reads == 0)
    clipboard.pasting()
    #expect(board.reads == 1)
    let copied = ClipboardText("copied here")
      .map(ClipboardCopy.text)
    #expect(clipboard.copied() == copied)
    #expect(clipboard.copied() == nil)
  }

  @Test("a copy marked private is never read")
  func privateNeverRead() {
    let (clipboard, board) = made()
    board.isPrivate = true
    clipboard.pasting()
    #expect(board.reads == 0)
    #expect(clipboard.copied() == nil)
  }

  @Test("the same copy isn't read twice, nor what the Mac's copy put here")
  func sameCopyOnce() throws {
    let (clipboard, board) = made()
    clipboard.pasting()
    _ = clipboard.copied()
    clipboard.pasting()
    #expect(board.reads == 1)
    clipboard.write(try #require(ClipboardText("from the Mac")))
    #expect(board.text == "from the Mac")
    clipboard.pasting()
    #expect(board.reads == 1)
    #expect(clipboard.copied() == nil)
  }

  private func made() -> (MobileClipboard, Board) {
    let board = Board()
    let clipboard = MobileClipboard(
      changeCount: { board.count },
      isPrivate: { board.isPrivate },
      read: {
        board.reads += 1
        return board.text
      },
      put: { text in
        board.text = text
        board.count += 1
      }
    )
    return (clipboard, board)
  }
}
