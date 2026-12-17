import EchoFront
import EchoLink
import EchoWire
import Foundation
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
    var picture: Data?
    var refusesPicture = false
    var writable = true
    // What was asked of it, in order: c for the change count, p whether private, h whether it has text, i how many
    // things it holds, t its text.
    var asked: [String] = []
  }

  // What each copy below was asked and gave, a ⌘V's and the row's Paste's, and what a ⌘V after it then pastes.
  private static let traces = [
    "⌘V text(11) ciphitc, then none",
    "row text(11) cphitc, then none",
    "⌘V marked cip, then none",
    "row marked cp, then marked",
    "⌘V notText ciph, then none",
    "row notText cphi, then notText",
    "⌘V none ci, then none",
    "row nothing cphi, then none",
    "⌘V nothing ciphitc, then none",
    "row nothing cphitc, then nothing",
    "⌘V tooLong ciphitc, then none",
    "row tooLong cphitc, then tooLong",
    "⌘V several ciphi, then none",
    "row several cphi, then several",
    "⌘V unreadable ciphit, then unreadable",
    "row unreadable cphit, then unreadable",
    "⌘V changed ciphitc, then text(11)",
    "row changed cphitc, then text(11)",
    "⌘V none ci, then none",
    "row text(11) cphitc, then none",
  ]

  @Test("what was copied here is read inside the paste and handed back to that paste alone")
  func readInsidePaste() async throws {
    let copied = try #require(ClipboardText("copied here"))
    let (clipboard, board) = made()
    let input = clipboard.reader()
    #expect(clipboard.pasting() == .success(.text(copied)))
    #expect(board.reads == 1)
    #expect(await input.copiedForPaste() == nil)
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

  @Test("a picture copied on the Mac goes on the clipboard here as its PNG, and the next ⌘V never sends it back")
  func pictureFromTheMac() {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    #expect(clipboard.pasting() != nil)
    let png = Data([0x89, 0x50, 0x4E, 0x47])
    #expect(input.writeFiles(.picture(png)))
    #expect(board.picture == png)
    #expect(clipboard.pasting() == nil)
    #expect(board.reads == 1)
  }

  @Test("a picture the clipboard here doesn't take is told as not written, and the clipboard keeps what it had")
  func pictureRefused() {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    board.refusesPicture = true
    #expect(!input.writeFiles(.picture(Data([0x89, 0x50, 0x4E, 0x47]))))
    #expect(board.text == "copied here")
  }

  @Test("the clipboard here can be written only while the system lets Echo write it")
  func writableAsTheSystemSays() {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    #expect(input.writable())
    board.writable = false
    #expect(!input.writable())
  }

  @Test("files copied on the Mac never go on the clipboard here, which keeps what it had")
  func filesFromTheMacStayOff() {
    let (clipboard, board) = made()
    let input = clipboard.reader()
    let count = board.count
    #expect(!input.writeFiles(.files([URL(filePath: "/kept/report.pdf")])))
    #expect(board.picture == nil)
    #expect(board.text == "copied here")
    #expect(board.count == count)
  }

  @Test("a ⌘V whose read failed pastes nothing and leaves the copy for the next ⌘V")
  func failedReadKeepsCopy() throws {
    let copied = try #require(ClipboardText("copied here"))
    let (clipboard, board) = made()
    _ = clipboard.reader()
    board.refuses = true
    #expect(clipboard.pasting() == .failure(.unreadable))
    board.refuses = false
    #expect(clipboard.pasting() == .success(.text(copied)))
  }

  @Test("a ⌘V pastes nothing copied while it read, and leaves the new copy for the next ⌘V")
  func pasteChanged() throws {
    let copied = try #require(ClipboardText("copied here"))
    let (clipboard, board) = made()
    _ = clipboard.reader()
    board.copiesWhileRead = true
    #expect(clipboard.pasting() == .failure(.changed))
    board.copiesWhileRead = false
    #expect(clipboard.pasting() == .success(.text(copied)))
  }

  @Test("the row's Paste reads what was copied here, even a copy already sent, and gives it back each time")
  func rowPasteReads() throws {
    let (clipboard, board) = made()
    board.text = "hello"
    board.count = 4
    _ = clipboard.reader()
    let hello = try #require(ClipboardText("hello"))
    #expect(clipboard.pastingFromRow() == .success(.text(hello)))
    #expect(clipboard.pastingFromRow() == .success(.text(hello)))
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
    #expect(clipboard.pasting() == .success(.text(hello)))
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
    #expect(clipboard.pastingFromRow() == .success(.text(try #require(ClipboardText(longest)))))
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

  @Test(
    "a ⌘V and the row's Paste ask the clipboard the same things in the same order, and keep what they keep"
  )
  func readTraces() {
    let long = String(repeating: "a", count: ClipboardText.longest + 1)
    // Each copy: whether marked private, its text, how many things it holds, whether its read fails, whether a new
    // copy comes while it is read.
    let copies: [(Bool, String?, Int, Bool, Bool)] = [
      (false, "copied here", 1, false, false), (true, "copied here", 1, false, false), (false, nil, 1, false, false),
      (false, nil, 0, false, false), (false, "", 1, false, false), (false, long, 1, false, false),
      (false, "copied here", 2, false, false), (false, "copied here", 1, true, false),
      (false, "copied here", 1, false, true), (false, "copied here", 0, false, false),
    ]
    var lines: [String] = []
    for (isPrivate, text, items, refuses, copiesWhileRead) in copies {
      for row in [false, true] {
        let (clipboard, board) = made()
        _ = clipboard.reader()
        (board.isPrivate, board.text, board.items) = (isPrivate, text, items)
        (board.refuses, board.copiesWhileRead) = (refuses, copiesWhileRead)
        board.count = 2
        board.asked = []
        let first = row ? clipboard.pastingFromRow() : clipboard.pasting()
        let asked = board.asked.joined()
        board.copiesWhileRead = false
        let next = clipboard.pasting()
        lines.append("\(row ? "row" : "⌘V") \(said(first)) \(asked), then \(said(next))")
      }
    }
    #expect(lines == Self.traces)
  }

  // A paste's result in short.
  private func said(_ result: Result<PasteRead, PasteMiss>?) -> String {
    switch result {
    case nil: "none"
    case .success(.text(let text)): "text(\(text.text.count))"
    case .success(.transfer): "transfer"
    case .failure(let miss): "\(miss)"
    }
  }

  private func made() -> (MobileClipboard, Board) {
    let board = Board()
    let pasteboard = Pasteboard(
      changeCount: {
        board.asked.append("c")
        return board.count
      },
      isPrivate: {
        board.asked.append("p")
        return board.isPrivate
      },
      hasText: {
        board.asked.append("h")
        return board.text != nil
      },
      items: {
        board.asked.append("i")
        return board.items
      },
      text: {
        board.asked.append("t")
        board.reads += 1
        if board.copiesWhileRead {
          board.count += 1
        }
        return board.refuses ? nil : board.text
      },
      put: { text in
        board.text = text
        board.picture = nil
        board.count += 1
      },
      hasPicture: { board.picture != nil },
      putPicture: { png in
        guard !board.refusesPicture else {
          return false
        }
        board.picture = png
        board.text = nil
        board.count += 1
        return true
      },
      writable: { board.writable }
    )
    return (MobileClipboard(pasteboard), board)
  }
}
