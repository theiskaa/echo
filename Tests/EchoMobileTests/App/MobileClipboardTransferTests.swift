import EchoFront
import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoMobile

/// A picture or files copied on this device, read inside the person's paste as that paste's own, which its ⌘V takes:
/// once, never when marked private, the newest kind first, read again when the copy changed while it was read or its
/// app never handed it all over, and going again only as itself, while nothing newer was copied or written here.
@Suite(.timeLimit(.minutes(1)))
@MainActor
final class MobileClipboardTransferTests {
  // A clipboard under test: the types of each item, whether it has text, its picture and its items' files, its change
  // count, and how often its picture and items were read.
  private final class Board {
    var types: [[String]] = [["public.png"]]
    var text: String?
    var picture: Data? = Data([1])
    var handed: [HandedItem] = []
    var count = 1
    var isPrivate = false
    var copiesWhileRead = false
    // Whether a picture written from the Mac goes on.
    var writes = false
    var pictureReads = 0
    var itemReads = 0

    // A new copy of files, each of the types given.
    func copy(files: [HandedItem], types: [[String]]) {
      handed = files
      self.types = types
      picture = nil
      count += 1
    }

    // A new copy of a picture.
    func copy(picture png: Data) {
      types = [["public.png"]]
      text = nil
      picture = png
      count += 1
    }
  }

  // Echo's own folder for what other apps hand it, made fresh for each test and removed after it.
  private let copies = URL.temporaryDirectory.appending(path: "Echo paste \(UUID())", directoryHint: .isDirectory)
  private let clock = ManualClock()
  private let board = Board()

  isolated deinit {
    try? FileManager.default.removeItem(at: copies)
  }

  // What a paste read, as the copy its ⌘V takes.
  private func held(_ read: Result<PasteRead, PasteMiss>?) -> HeldCopy? {
    guard case .success(.transfer(let copy)) = read else {
      Issue.record("no files or picture were read: \(String(describing: read))")
      return nil
    }
    return copy
  }

  // What the ⌘V of a paste that read files or a picture sends.
  private func taken(_ read: Result<PasteRead, PasteMiss>?) async -> PasteCopy? {
    await held(read)?
      .take()
  }

  private func exists(_ file: URL) -> Bool {
    FileManager.default.fileExists(atPath: file.path(percentEncoded: false))
  }

  @Test("a picture copied here is read inside the paste as a PNG, and that paste's ⌘V alone sends it")
  func pictureOnce() async {
    let (clipboard, _) = made()
    #expect(await taken(clipboard.pasting())?.copy == .picture(Data([1])))
    #expect(board.pictureReads == 1)
    #expect(clipboard.pasting() == nil)
    #expect(board.pictureReads == 1)
  }

  @Test("files copied here are copied into Echo's folder in the paste, in the order chosen, and go once they came")
  func filesOnce() async throws {
    let (clipboard, _) = made()
    let files = [HandedItem.written("report"), .written("notes", types: ["public.plain-text"])]
    board.copy(files: files, types: [["com.adobe.pdf"], ["public.plain-text"]])
    let sent = try #require(await taken(clipboard.pasting()))
    #expect(board.itemReads == 1)
    guard case .files(let copied) = sent.copy else {
      Issue.record("no files were sent")
      return
    }
    #expect(copied.map(\.lastPathComponent) == ["report.pdf", "notes.txt"])
    let folder = copies.path(percentEncoded: false)
    let paths = copied.map { $0.path(percentEncoded: false) }
    #expect(paths.allSatisfy { $0.hasPrefix(folder) })
    #expect(clipboard.pasting() == nil)
  }

  @Test("a picture or files marked private are never read, and the paste says so")
  func privateNeverRead() {
    let (clipboard, _) = made()
    board.isPrivate = true
    #expect(clipboard.pasting() == .failure(.marked))
    board.copy(files: [.written("report")], types: [["com.adobe.pdf"]])
    #expect(clipboard.pasting() == .failure(.marked))
    #expect(board.pictureReads == 0)
    #expect(board.itemReads == 0)
  }

  @Test("text with a picture goes as its text; a file by its place goes as the document, never the name's text")
  func severalKinds() async throws {
    let (clipboard, _) = made()
    board.types = [["public.utf8-plain-text", "public.png"]]
    board.text = "cells"
    #expect(clipboard.pasting() == .success(.text(try #require(ClipboardText("cells")))))
    let types = ["public.file-url", "public.utf8-plain-text", "com.adobe.pdf"]
    board.copy(files: [.written("report", types: types)], types: [types])
    let sent = try #require(await taken(clipboard.pasting()))
    #expect(sent.copy.files?.map(\.lastPathComponent) == ["report.pdf"])
    #expect(board.pictureReads == 0)
  }

  @Test("a copy of a kind that doesn't go stops the paste, and the next ⌘V pastes the Mac's own copy")
  func kindThatDoesntGo() {
    let (clipboard, _) = made()
    board.types = [["public.url"]]
    #expect(clipboard.pasting() == .failure(.notText))
    #expect(clipboard.pasting() == nil)
  }

  @Test("files beside an item of a kind that doesn't go are never copied in part: the paste stops and says why")
  func partKindThatDoesntGo() {
    let (clipboard, _) = made()
    let copies = Recorder<ItemChoice>()
    let link = HandedItem.written("link", types: ["public.url"], copies: copies)
    board.copy(files: [.written("report", copies: copies), link], types: [["com.adobe.pdf"], ["public.url"]])
    #expect(clipboard.pasting() == .failure(.notText))
    #expect(copies.all.isEmpty)
    #expect(board.itemReads == 0)
  }

  @Test("a picture replaced while it was read pastes nothing, and the next ⌘V reads the new copy")
  func replacedWhileRead() {
    let (clipboard, _) = made()
    board.copiesWhileRead = true
    #expect(clipboard.pasting() == .failure(.changed))
    board.copiesWhileRead = false
    _ = held(clipboard.pasting())
    #expect(board.pictureReads == 2)
  }

  @Test("files their app never hands over in time paste nothing, say they weren't ready, and are read again")
  func filesNeverHanded() async {
    let (clipboard, _) = made()
    let stops = Recorder<String>()
    board.copy(files: [.neverHanded("report", stops: stops)], types: [["com.adobe.pdf"]])
    let copy = held(clipboard.pasting())
    let sent = Task { await copy?.take() }
    await clock.until(asleep: MobileClipboard.patience)
    clock.advance(by: MobileClipboard.patience)
    #expect(await sent.value?.copy == .unusable(.notReady))
    #expect(stops.all == ["report"])
    _ = held(clipboard.pasting())
    #expect(board.itemReads == 2)
  }

  @Test("files of which only some were handed over paste none, say Echo couldn't copy them, and are read again")
  func someFilesMissing() async {
    let (clipboard, _) = made()
    board.copy(files: [.written("a"), .written("b", fails: true)], types: [["com.adobe.pdf"], ["com.adobe.pdf"]])
    #expect(await taken(clipboard.pasting())?.copy == .unusable(.notCopied))
    let left = (try? FileManager.default.subpathsOfDirectory(atPath: copies.path(percentEncoded: false))) ?? []
    #expect(left.isEmpty)
    _ = held(clipboard.pasting())
    #expect(board.itemReads == 2)
  }

  @Test("files Echo has no room to copy here say so, and are read again by the next ⌘V, not marked as read")
  func noRoomForCopies() throws {
    try Data()
      .write(to: copies)
    let (clipboard, _) = made()
    board.copy(files: [.written("report")], types: [["com.adobe.pdf"]])
    #expect(clipboard.pasting() == .failure(.notCopied))
    #expect(clipboard.pasting() == .failure(.notCopied))
  }

  @Test("a copy that never reached the Mac goes again with the next ⌘V, unless a newer one was read since")
  func againUnlessNewer() async throws {
    let (clipboard, input) = made()
    let sent = try #require(await taken(clipboard.pasting()))
    input.again(sent.number)
    #expect(await taken(clipboard.pasting())?.copy == .picture(Data([1])))
    board.types = [["public.utf8-plain-text"]]
    board.text = "newer"
    board.count += 1
    #expect(clipboard.pasting() == .success(.text(try #require(ClipboardText("newer")))))
    input.again(sent.number)
    #expect(clipboard.pasting() == nil)
  }

  @Test("a read given back after the same copy was read again since leaves the newer read as it is")
  func oldReadGivenBack() async throws {
    let (clipboard, input) = made()
    let first = try #require(await taken(clipboard.pasting()))
    input.again(first.number)
    let second = try #require(await taken(clipboard.pasting()))
    input.again(first.number)
    #expect(clipboard.pasting() == nil)
    input.again(second.number)
    #expect(await taken(clipboard.pasting())?.copy == .picture(Data([1])))
  }

  @Test("a read that failed takes nothing: the copy an earlier read took is still given back by that read")
  func failedReadOwnsNothing() async throws {
    let (clipboard, input) = made()
    let first = try #require(await taken(clipboard.pasting()))
    let png = board.picture
    board.picture = nil
    #expect(clipboard.pastingFromRow() == .failure(.unreadable))
    board.picture = png
    input.again(first.number)
    #expect(await taken(clipboard.pasting())?.copy == .picture(Data([1])))
  }

  @Test("a transfer that never landed sends again only its own copy, never a newer one handed out since")
  func againOnlyItsOwn() async throws {
    let (clipboard, input) = made()
    let first = try #require(await taken(clipboard.pasting()))
    board.copy(picture: Data([2]))
    let second = try #require(await taken(clipboard.pasting()))
    input.again(first.number)
    #expect(clipboard.pasting() == nil)
    input.again(second.number)
    #expect(await taken(clipboard.pasting())?.copy == .picture(Data([2])))
  }

  @Test("text or a picture written here from the Mac means a copy given back is never read again")
  func writtenCopyEndsTheRetry() async throws {
    let (clipboard, input) = made()
    let sent = try #require(await taken(clipboard.pasting()))
    input.again(sent.number)
    input.writeText(try #require(ClipboardText("from the Mac")))
    #expect(clipboard.pasting() == nil)
    board.copy(picture: Data([2]))
    let next = try #require(await taken(clipboard.pasting()))
    input.again(next.number)
    board.writes = true
    #expect(input.writeFiles(.picture(Data([3]))))
    #expect(clipboard.pasting() == nil)
    #expect(board.pictureReads == 2)
  }

  @Test("a copy whose ⌘V never went is read again by the next ⌘V, unless a newer one was copied since")
  func unreadUnlessNewer() throws {
    let (clipboard, _) = made()
    _ = held(clipboard.pasting())
    clipboard.unread()
    _ = held(clipboard.pasting())
    #expect(board.pictureReads == 2)
    board.types = [["public.utf8-plain-text"]]
    board.text = "newer"
    board.count += 1
    clipboard.unread()
    #expect(clipboard.pasting() == .success(.text(try #require(ClipboardText("newer")))))
    #expect(clipboard.pasting() == nil)
  }

  @Test("files dropped unsent while their app still handed them over are read afresh by the next ⌘V, never failed")
  func droppedReadAfresh() async throws {
    let (clipboard, input) = made()
    let stops = Recorder<String>()
    board.copy(files: [.neverHanded("report", stops: stops)], types: [["com.adobe.pdf"]])
    var dropped = held(clipboard.pasting())
    input.again(try #require(dropped).number)
    dropped = nil
    #expect(stops.all == ["report"])
    board.handed = [.written("report")]
    let sent = try #require(await taken(clipboard.pasting()))
    #expect(sent.copy.files?.map(\.lastPathComponent) == ["report.pdf"])
    #expect(board.itemReads == 2)
    #expect(dropped == nil)
  }

  @Test("files a paste sent stay while their transfer goes, though newer files are handed out, and go after it")
  func filesStayWhileSent() async throws {
    let (clipboard, _) = made()
    board.copy(files: [.written("first")], types: [["com.adobe.pdf"]])
    var first = held(clipboard.pasting())
    let sent = try #require(await first?.take())
    let files = try #require(sent.copy.files)
    board.copy(files: [.written("second")], types: [["com.adobe.pdf"]])
    var second = held(clipboard.pasting())
    _ = await second?.take()
    first = nil
    second = nil
    #expect(files.allSatisfy(exists))
    sent.done()
    #expect(!files.contains(where: exists))
  }

  @Test("files a paste sent go as soon as their transfer is over, though nothing else is read or copied")
  func filesGoOnceSent() async throws {
    let (clipboard, _) = made()
    board.copy(files: [.written("report")], types: [["com.adobe.pdf"]])
    var copy = held(clipboard.pasting())
    let sent = try #require(await copy?.take())
    let files = try #require(sent.copy.files)
    copy = nil
    #expect(files.allSatisfy(exists))
    sent.done()
    #expect(!files.contains(where: exists))
    #expect(copy == nil)
  }

  @Test("a picture is never written into Line's line, which takes text alone, and stays unread for the next ⌘V")
  func lineTakesTextAlone() {
    let (clipboard, _) = made()
    #expect(clipboard.pastingIntoLine() == .failure(.notText))
    #expect(board.pictureReads == 0)
    _ = held(clipboard.pasting())
  }

  private func made() -> (MobileClipboard, ClipboardSeam) {
    let board = board
    let pasteboard = Pasteboard(
      changeCount: { board.count },
      isPrivate: { board.isPrivate },
      hasText: { board.text != nil },
      items: { board.types.count },
      text: { board.text },
      put: { _ in },
      hasPicture: { board.picture != nil },
      putPicture: { _ in
        guard board.writes else {
          return false
        }
        board.count += 1
        return true
      },
      types: { board.types },
      picture: {
        board.pictureReads += 1
        if board.copiesWhileRead {
          board.count += 1
        }
        return board.picture
      },
      handed: {
        board.itemReads += 1
        return board.handed
      }
    )
    let clock = clock
    let clipboard = MobileClipboard(pasteboard, copies: copies) { try await clock.sleep(for: $0) }
    return (clipboard, clipboard.reader())
  }
}
