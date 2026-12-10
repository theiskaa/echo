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
    var refuses = false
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

  @Test("the row's Paste reads what was copied here, even a copy already sent, and hands it on once")
  func rowPasteReads() {
    let (clipboard, board) = made()
    board.text = "hello"
    board.count = 4
    let reader = clipboard.reader()
    #expect(clipboard.pastingFromRow())
    #expect(reader.copiedForPaste() != nil)
    #expect(reader.copiedForPaste() == nil)
    #expect(clipboard.pastingFromRow())
    #expect(board.reads == 2)
  }

  @Test("the row's Paste never reads a private copy, and goes on to paste what the Mac holds")
  func rowPastePrivate() {
    let (clipboard, board) = made()
    board.text = "secret"
    board.isPrivate = true
    let reader = clipboard.reader()
    #expect(clipboard.pastingFromRow())
    #expect(reader.copiedForPaste() == nil)
    #expect(board.reads == 0)
  }

  @Test("a read the person refused from the row's Paste leaves the copy for the next ⌘V")
  func refusedReadKeepsCopy() {
    let (clipboard, board) = made()
    board.text = "hello"
    board.count = 7
    let reader = clipboard.reader()
    board.refuses = true
    #expect(!clipboard.pastingFromRow())
    board.refuses = false
    clipboard.pasting()
    #expect(reader.copiedForPaste() != nil)
  }

  @Test("the row's Paste stops when nothing was copied here, without reading")
  func rowPasteNothing() {
    let (clipboard, board) = made()
    board.text = nil
    _ = clipboard.reader()
    #expect(!clipboard.pastingFromRow())
    #expect(board.reads == 0)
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
      hasText: { board.text != nil },
      text: {
        board.reads += 1
        return board.refuses ? nil : board.text
      },
      put: { text in
        board.text = text
        board.count += 1
      }
    )
    return (MobileClipboard(pasteboard), board)
  }
}
