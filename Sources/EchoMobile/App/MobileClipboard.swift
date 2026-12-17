import EchoFront
import EchoLink
import EchoWire
import Foundation

/// This device's clipboard as visits' inputs read and write it. iOS asks the person each time an app reads what
/// another copied, unless it reads inside a paste the person made: so what was copied here is read inside the stage's
/// own paste, as ⌘V goes to the Mac, and in a tap of the keys row's Paste, where iOS may ask. Each paste gets what it
/// read back at once and carries it to the Mac for its own ⌘V, so a second paste never changes what the first sends.
/// Each input reads through a reader of its own (``reader()``), as each input on a Mac reads afresh: a copy one visit
/// sent goes again with the next visit's first ⌘V. Text goes, a picture as it was copied, and files as copies in
/// Echo's own folder, as a Mac sends its own (``CopyKind``); never a copy its app marked private on any of its items,
/// never the same copy twice to one input from the stage's paste, and never what that input's Mac copy put here; a new
/// copy that can't go pastes nothing, never the Mac's older one. Files or a picture a paste read are that paste's own
/// (``StagedCopy``), which its ⌘V takes in its turn; what a ⌘V read but never sent, or that was never pasted on the
/// Mac, is read again by the next ⌘V while it is still the copy here. Text or a picture copied on the Mac is
/// written here, on this device alone, the picture as a PNG, which never asks, and only while the system lets Echo
/// write; files copied there are never put here.
final class MobileClipboard {
  /// How long a ⌘V waits for files copied here to be handed over by their app before it pastes nothing: a photo or a
  /// document on the device comes within a moment, and one still to be downloaded may not.
  static let patience = Duration.seconds(10)

  // What one input has read or written last, by the clipboard's change count then, and which read took it: each read
  // has a number of its own, which a paste that never went gives back. Only a read that took the copy owns it; one
  // that failed leaves it as it was.
  private final class Reader {
    private(set) var seen: Int?
    // The read that took what was seen; nil when it was written here, or nothing was.
    private var owner: Int?
    private(set) var number = 0

    // The number of a read about to be made.
    func next() -> Int {
      number += 1
      return number
    }

    // The read numbered `read` took the copy made at `count`.
    func took(_ count: Int, by read: Int) {
      seen = count
      owner = read
    }

    // Something was written here at `count`, which no read made before gives back.
    func wrote(_ count: Int) {
      seen = count
      owner = nil
    }

    // What the read numbered `read` took is read again by the next ⌘V, unless something newer was taken or written
    // since.
    func unread(_ read: Int) {
      if owner == read {
        seen = nil
        owner = nil
      }
    }
  }

  private let pasteboard: Pasteboard
  private let copies: URL
  private let pause: @Sendable (Duration) async throws -> Void
  // The reader of the input made last, which the person's paste reads for.
  private var current: Reader?

  /// Creates the clipboard over the system's.
  ///
  /// - Parameters:
  ///   - pasteboard: The system's clipboard.
  ///   - copies: Echo's own folder, where files copied here are copied before they go.
  ///   - pause: Waits for a while, or throws once cancelled; the real clock unless given.
  init(
    _ pasteboard: Pasteboard,
    copies: URL = .temporaryDirectory,
    pause: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
  ) {
    self.pasteboard = pasteboard
    self.copies = copies
    self.pause = pause
  }

  /// A reader for a new input, which the person's paste reads for from now on, having read nothing yet. Its ⌘V looks
  /// at the clipboard only through what the paste read (``pasting()``, ``pastingFromRow()``), so the input's own read
  /// finds nothing.
  ///
  /// - Returns: The input's clipboard.
  func reader() -> ClipboardSeam {
    let reader = Reader()
    current = reader
    let pasteboard = pasteboard
    return ClipboardSeam(
      copiedForPaste: { nil },
      copiedText: { nil },
      again: { reader.unread($0) },
      writeText: { text in
        pasteboard.put(text.text)
        reader.wrote(pasteboard.changeCount())
      },
      writeFiles: { files in
        guard case .picture(let png) = files, pasteboard.putPicture(png) else {
          return false
        }
        reader.wrote(pasteboard.changeCount())
        return true
      },
      count: { pasteboard.changeCount() },
      writable: { pasteboard.writable() }
    )
  }

  /// The person pasted with ⌘V or the system's Paste: what was copied since the last copy the input read or wrote is
  /// read now, inside their paste, to go ahead of that ⌘V alone. With nothing new copied, the ⌘V pastes what the Mac
  /// holds, as with nothing copied here at all. A new copy that can't go stops the paste, so the Mac's older copy is
  /// never pasted in its place: one marked private, of several things, of a kind that doesn't go or too long counts as
  /// read, so the next ⌘V pastes the Mac's own copy, as the person then chooses; one whose read failed, that was
  /// replaced while it was read, or that Echo couldn't copy, is read again by the next ⌘V.
  ///
  /// - Returns: The text to send ahead of the ⌘V, or the files or picture it takes, or why nothing pastes; nil when
  ///   nothing new was copied.
  func pasting() -> Result<PasteRead, PasteMiss>? {
    guard let current else {
      return nil
    }
    let count = pasteboard.changeCount()
    guard count != current.seen, pasteboard.items() > 0 else {
      return nil
    }
    let number = current.next()
    let read = read(count, for: current, numbered: number, noText: .notText)
    if read != .failure(.unreadable), read != .failure(.changed), read != .failure(.notCopied) {
      current.took(count, by: number)
    }
    return read
  }

  /// The number of the last read the person's paste made, which a paste that never got there gives back
  /// (``ClipboardSeam/again``); 0 before any.
  var lastRead: Int {
    current?.number ?? 0
  }

  /// The person pasted with the keys row's Paste, which pastes what was copied here and nothing else: it is read now,
  /// in their tap, which iOS may ask them to allow, and counts as read, so the next ⌘V doesn't send it again. A copy
  /// marked private is never read, which never asks. Whatever stops the read leaves what was read before as it was.
  ///
  /// - Returns: The text, or the files or picture the paste's ⌘V takes, or why none goes, when nothing of it may go to
  ///   the Mac.
  func pastingFromRow() -> Result<PasteRead, PasteMiss> {
    guard let current else {
      return .failure(.nothing)
    }
    let count = pasteboard.changeCount()
    let number = current.next()
    let read = read(count, for: current, numbered: number, noText: pasteboard.items() > 0 ? .notText : .nothing)
    if case .success = read {
      current.took(count, by: number)
    }
    return read
  }

  /// A paste read the clipboard but its ⌘V never went: what it read is read again by the next ⌘V, while nothing newer
  /// was read or written since.
  func unread() {
    if let current {
      current.unread(current.number)
    }
  }

  /// The person pasted into Line's line, which takes text alone: it is read now, in their paste, and never counts as
  /// read, as it sends nothing to the Mac's clipboard, so the next ⌘V in Live still sends it.
  ///
  /// - Returns: The text, or why none is written.
  func pastingIntoLine() -> Result<ClipboardText, PasteMiss> {
    guard let current else {
      return .failure(.nothing)
    }
    let count = pasteboard.changeCount()
    let read = read(
      count,
      for: current,
      numbered: current.number,
      noText: pasteboard.items() > 0 ? .notText : .nothing,
      takesTransfers: false
    )
    switch read {
    case .success(.text(let text)): return .success(text)
    case .success(.transfer): return .failure(.notText)
    case .failure(let miss): return .failure(miss)
    }
  }

  // The copy made at `count`, read for a paste, or why it can't go: never read when marked private on any of its
  // items, which never asks, nor when it is of a kind that doesn't go, which says `noText`, or text of several things.
  // Files go only when each item is a file or a picture Echo takes, as a paste of part of a copy would paste what the
  // person never copied. Files or a picture are the paste's own, the files' copies started now, while the paste lets
  // them be read. A copy made while it was read, as while iOS asked the person, is the newer one, which may be marked
  // private or not the one they chose, and a later paste reads.
  private func read(
    _ count: Int,
    for reader: Reader,
    numbered number: Int,
    noText: @autoclosure () -> PasteMiss,
    takesTransfers: Bool = true
  ) -> Result<PasteRead, PasteMiss> {
    guard !pasteboard.isPrivate() else {
      return .failure(.marked)
    }
    switch CopyKind.of(pasteboard.types(), hasText: pasteboard.hasText()) {
    case .text:
      return readText(count)
        .map(PasteRead.text)
    case .picture where takesTransfers:
      guard let png = pasteboard.picture() else {
        return .failure(.unreadable)
      }
      guard pasteboard.changeCount() == count else {
        return .failure(.changed)
      }
      return .success(.transfer(held(StagedCopy(picture: png, count: count), numbered: number, for: reader)))
    case .files where takesTransfers:
      let items = pasteboard.handed()
      guard pasteboard.changeCount() == count else {
        return .failure(.changed)
      }
      guard !items.isEmpty, items.allSatisfy({ $0.choice != nil }) else {
        return .failure(noText())
      }
      let handing: ItemHandOver?
      do {
        handing = try ItemHandOver.start(items, in: copies)
      } catch {
        return .failure(.notCopied)
      }
      guard let handing else {
        return .failure(noText())
      }
      let staged = StagedCopy(files: handing, count: count, patience: Self.patience, pause: pause)
      return .success(.transfer(held(staged, numbered: number, for: reader)))
    case .picture, .files, nil:
      return .failure(noText())
    }
  }

  // The copy's text, or why it can't go.
  private func readText(_ count: Int) -> Result<ClipboardText, PasteMiss> {
    guard pasteboard.items() <= 1 else {
      return .failure(.several)
    }
    guard let text = pasteboard.text() else {
      return .failure(.unreadable)
    }
    guard pasteboard.changeCount() == count else {
      return .failure(.changed)
    }
    guard !text.isEmpty else {
      return .failure(.nothing)
    }
    guard let copied = ClipboardText(text) else {
      return .failure(.tooLong)
    }
    return .success(copied)
  }

  // A copy one ⌘V takes in its turn, once its app handed it over, by the number of the read that took it: what didn't
  // all come is read again by the next ⌘V, while nothing newer was read or written since.
  private func held(_ staged: StagedCopy, numbered number: Int, for reader: Reader) -> HeldCopy {
    HeldCopy(number: number) {
      switch await staged.sent() {
      case .success(let copy):
        return PasteCopy(copy, number: number, done: staged.hold())
      case .failure(let miss):
        reader.unread(number)
        return PasteCopy(.unusable(miss), number: number)
      }
    }
  }
}
