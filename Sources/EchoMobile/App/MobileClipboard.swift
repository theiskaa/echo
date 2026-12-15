import EchoFront
import EchoLink
import EchoWire

/// This device's clipboard as visits' inputs read and write it. iOS asks the person each time an app reads what
/// another copied, unless it reads inside a paste the person made: so what was copied here is read inside the stage's
/// own paste, as ⌘V goes to the Mac, and in a tap of the keys row's Paste, where iOS may ask. Each paste gets what it
/// read back at once and carries it to the Mac with its own ⌘V, so a second paste never changes what the first sends.
/// Each input reads through a reader of its own (``reader()``), as each input on a Mac reads afresh: a copy one visit
/// sent goes again with the next visit's first ⌘V. Only text goes, never a copy its app marked private, never the same
/// copy twice to one input from the stage's paste, and never what that input's Mac copy put here; a new copy that
/// can't go pastes nothing, never the Mac's older one. Text or a picture copied on the Mac is written here, on this
/// device alone, the picture as a PNG, which never asks, and only while the system lets Echo write; files copied there
/// are never put here.
final class MobileClipboard {
  // What one input has read: the copy last read or written, by the change count then.
  private final class Reader {
    var seen: Int?
  }

  private let pasteboard: Pasteboard
  // The reader of the input made last, which the person's paste reads for.
  private var current: Reader?

  /// Creates the clipboard over the system's.
  ///
  /// - Parameter pasteboard: The system's clipboard.
  init(_ pasteboard: Pasteboard) {
    self.pasteboard = pasteboard
  }

  /// A reader for a new input, which the person's paste reads for from now on, having read nothing yet. Its ⌘V never
  /// looks at the clipboard itself: each paste hands its own copy on (``pasting()``, ``pastingFromRow()``).
  ///
  /// - Returns: The input's clipboard.
  func reader() -> ClipboardSeam {
    let reader = Reader()
    current = reader
    let pasteboard = pasteboard
    return ClipboardSeam(
      copiedForPaste: { nil },
      copiedText: { nil },
      again: {},
      writeText: { text in
        pasteboard.put(text.text)
        reader.seen = pasteboard.changeCount()
      },
      writeFiles: { files in
        guard case .picture(let png) = files, pasteboard.putPicture(png) else {
          return false
        }
        reader.seen = pasteboard.changeCount()
        return true
      },
      count: { pasteboard.changeCount() },
      writable: { pasteboard.writable() }
    )
  }

  /// The person pasted with ⌘V or the system's Paste: what was copied since the last copy the input read or wrote is
  /// read now, inside their paste, to go ahead of that ⌘V alone. With nothing new copied, the ⌘V pastes what the Mac
  /// holds, as with nothing copied here at all. A new copy that can't go stops the paste, so the Mac's older copy is
  /// never pasted in its place: one marked private, of several things, with no text or too long counts as read, so the
  /// next ⌘V pastes the Mac's own copy, as the person then chooses; one whose read failed, or that was replaced while
  /// it was read, is read again by the next ⌘V.
  ///
  /// - Returns: The text to send ahead of the ⌘V, or why nothing pastes; nil when nothing new was copied.
  func pasting() -> Result<ClipboardText, PasteMiss>? {
    guard let current else {
      return nil
    }
    let count = pasteboard.changeCount()
    guard count != current.seen, pasteboard.items() > 0 else {
      return nil
    }
    let read = read(count, noText: .notText)
    if read != .failure(.unreadable), read != .failure(.changed) {
      current.seen = count
    }
    return read
  }

  // The copy made at `count`, read for a paste, or why it can't go: never read when marked private, which never asks,
  // nor when it holds no text, which says `noText`, or several things. A copy made while it was read, as while iOS
  // asked the person, is the newer one, which may be marked private or not the one they chose, and a later paste reads.
  private func read(_ count: Int, noText: @autoclosure () -> PasteMiss) -> Result<ClipboardText, PasteMiss> {
    guard !pasteboard.isPrivate() else {
      return .failure(.marked)
    }
    guard pasteboard.hasText() else {
      return .failure(noText())
    }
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

  /// The person pasted with the keys row's Paste, which pastes what was copied here and nothing else: it is read now,
  /// in their tap, which iOS may ask them to allow, and counts as read, so the next ⌘V doesn't send it again. A copy
  /// marked private is never read, which never asks. Whatever stops the read leaves what was read before as it was.
  ///
  /// - Returns: The text, or why none goes, when nothing of it may go to the Mac.
  /// - Parameter marksRead: Whether it counts as read, so the next ⌘V doesn't send it again: not for a paste into
  ///   Line's line, which sends nothing to the Mac's clipboard.
  func pastingFromRow(marksRead: Bool = true) -> Result<ClipboardText, PasteMiss> {
    guard let current else {
      return .failure(.nothing)
    }
    let count = pasteboard.changeCount()
    let read = read(count, noText: pasteboard.items() > 0 ? .notText : .nothing)
    if marksRead, case .success = read {
      current.seen = count
    }
    return read
  }
}
