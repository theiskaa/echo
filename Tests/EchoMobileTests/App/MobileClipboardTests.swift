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
    var items = 1
    var copiesWhileRead = false
    var reads = 0
  }

  @Test("what was copied here is read inside the paste and handed back to that paste alone")
  func readInsidePaste() throws {
    let copied = try #require(ClipboardText("copied here"))
    let (clipboard, board) = made()
    let input = clipboard.reader()
    #expect(clipboard.pasting() == .success(copied))
    #expect(board.reads == 1)
    #expect(input.copiedForPaste() == nil)
  }

  @Test("a new copy marked private is never read and stops the ⌘V, and the next ⌘V pastes the Mac's own copy")
  func privateNeverRead() {
    let (clipboard, board) = made()
    _ = clipboard.reader()
    board.isPrivate = true
    #expect(clipboard.pasting() == .failure(.marked))
    #expect(clipboard.pasting() == nil)
    #expect(board.reads == 0)
  }

  @Test("a new copy with no text, or too long, stops the ⌘V rather than paste the Mac's older copy; none doesn't")
  func unusableCopyStops() {
    let (clipboard, board) = made()
    _ = clipboard.reader()
    board.text = nil
    #expect(clipboard.pasting() == .failure(.notText))
    #expect(clipboard.pasting() == nil)
    board.items = 0
    board.count += 1
    #expect(clipboard.pasting() == nil)
    board.items = 1
    board.text = String(repeating: "a", count: ClipboardText.longest + 1)
    board.count += 1
    #expect(clipboard.pasting() == .failure(.tooLong))
    #expect(clipboard.pasting() == nil)
  }

  @Test("the same copy isn't read twice for one input, nor what that input's Mac copy put here")
  func sameCopyOnce() throws {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    #expect(clipboard.pasting() != nil)
    #expect(clipboard.pasting() == nil)
    #expect(board.reads == 1)
    input.writeText(try #require(ClipboardText("from the Mac")))
    #expect(board.text == "from the Mac")
    #expect(clipboard.pasting() == nil)
    #expect(board.reads == 1)
  }

  @Test("a ⌘V whose read failed pastes nothing and leaves the copy for the next ⌘V")
  func failedReadKeepsCopy() throws {
    let copied = try #require(ClipboardText("copied here"))
    let (clipboard, board) = made()
    _ = clipboard.reader()
    board.refuses = true
    #expect(clipboard.pasting() == .failure(.unreadable))
    board.refuses = false
    #expect(clipboard.pasting() == .success(copied))
  }

  @Test("a ⌘V pastes nothing copied while it read, and leaves the new copy for the next ⌘V")
  func pasteChanged() throws {
    let copied = try #require(ClipboardText("copied here"))
    let (clipboard, board) = made()
    _ = clipboard.reader()
    board.copiesWhileRead = true
    #expect(clipboard.pasting() == .failure(.changed))
    board.copiesWhileRead = false
    #expect(clipboard.pasting() == .success(copied))
  }

  @Test("the row's Paste reads what was copied here, even a copy already sent, and gives it back each time")
  func rowPasteReads() throws {
    let (clipboard, board) = made()
    board.text = "hello"
    board.count = 4
    _ = clipboard.reader()
    let hello = try #require(ClipboardText("hello"))
    #expect(clipboard.pastingFromRow() == .success(hello))
    #expect(clipboard.pastingFromRow() == .success(hello))
    #expect(board.reads == 2)
  }

  @Test("the row's Paste never reads a private copy, and says so")
  func rowPastePrivate() {
    let (clipboard, board) = made()
    board.text = "secret"
    board.isPrivate = true
    _ = clipboard.reader()
    #expect(clipboard.pastingFromRow() == .failure(.marked))
    #expect(board.reads == 0)
  }

  @Test("a read the person refused from the row's Paste says so, and leaves the copy for the next ⌘V")
  func refusedReadKeepsCopy() throws {
    let hello = try #require(ClipboardText("hello"))
    let (clipboard, board) = made()
    board.text = "hello"
    board.count = 7
    _ = clipboard.reader()
    board.refuses = true
    #expect(clipboard.pastingFromRow() == .failure(.unreadable))
    board.refuses = false
    #expect(clipboard.pasting() == .success(hello))
  }

  @Test("the row's Paste stops when nothing, or nothing but a picture, was copied here, without reading")
  func rowPasteNothing() {
    let (clipboard, board) = made()
    board.text = nil
    board.items = 0
    _ = clipboard.reader()
    #expect(clipboard.pastingFromRow() == .failure(.nothing))
    board.items = 1
    #expect(clipboard.pastingFromRow() == .failure(.notText))
    #expect(board.reads == 0)
  }

  @Test("the row's Paste stops on empty text")
  func rowPasteEmpty() {
    let (clipboard, board) = made()
    board.text = ""
    _ = clipboard.reader()
    #expect(clipboard.pastingFromRow() == .failure(.nothing))
  }

  @Test("the row's Paste and a ⌘V stop on a copy of several things, without reading, rather than send its first")
  func rowPasteSeveral() {
    let (clipboard, board) = made()
    board.items = 2
    _ = clipboard.reader()
    #expect(clipboard.pastingFromRow() == .failure(.several))
    board.count += 1
    #expect(clipboard.pasting() == .failure(.several))
    #expect(board.reads == 0)
  }

  @Test("the row's Paste sends text of the most that goes, and stops one byte over it")
  func rowPasteLimit() throws {
    let (clipboard, board) = made()
    _ = clipboard.reader()
    let longest = String(repeating: "a", count: ClipboardText.longest)
    board.text = longest
    #expect(clipboard.pastingFromRow() == .success(try #require(ClipboardText(longest))))
    board.text = String(repeating: "a", count: ClipboardText.longest + 1)
    board.count += 1
    #expect(clipboard.pastingFromRow() == .failure(.tooLong))
  }

  @Test("the row's Paste stops when something new was copied while it read, and the copy stays unread")
  func rowPasteChanged() {
    let (clipboard, board) = made()
    _ = clipboard.reader()
    board.copiesWhileRead = true
    #expect(clipboard.pastingFromRow() == .failure(.changed))
    board.copiesWhileRead = false
    #expect(clipboard.pasting() != nil)
  }

  @Test("a copy one visit sent goes again with the next visit's first ⌘V, as each input reads afresh")
  func eachInputReadsAfresh() {
    let (clipboard, board) = made()
    _ = clipboard.reader()
    #expect(clipboard.pasting() != nil)
    _ = clipboard.reader()
    #expect(clipboard.pasting() != nil)
    #expect(board.reads == 2)
  }

  private func made() -> (MobileClipboard, Board) {
    let board = Board()
    let pasteboard = Pasteboard(
      changeCount: { board.count },
      isPrivate: { board.isPrivate },
      hasText: { board.text != nil },
      items: { board.items },
      text: {
        board.reads += 1
        if board.copiesWhileRead {
          board.count += 1
        }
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
