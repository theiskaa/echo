import EchoFront
import EchoLink
import EchoWire

/// This device's clipboard as visits' inputs read and write it. iOS asks the person each time an app reads what
/// another copied, unless it reads inside a paste the person made: so what was copied here is read inside the stage's
/// own paste, as ⌘V goes to the Mac, and in a tap of the keys row's Paste, where iOS may ask. Each paste gets what it
/// read back at once and carries it to the Mac with its own ⌘V, so a second paste never changes what the first sends.
/// Each input reads through a reader of its own (``reader()``), as each input on a Mac reads afresh: a copy one visit
/// sent goes again with the next visit's first ⌘V. Only text goes, never a copy its app marked private, never the same
/// copy twice to one input from the stage's paste, and never what that input's Mac copy put here. A copy made on the
/// Mac is written here, which never asks.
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
      writeFiles: { _ in false },
      count: { pasteboard.changeCount() }
    )
  }

  /// The person pasted with ⌘V or the system's Paste: what was copied since the last copy the input read or wrote is
  /// read now, inside their paste, to go ahead of that ⌘V alone. A private copy, or one with no text, is never read,
  /// and the ⌘V pastes what the Mac holds. A copy counts as read only once its text was read, and is the one checked:
  /// a read that failed leaves it for the next ⌘V, and one copied while it read is not sent.
  ///
  /// - Returns: The text to send ahead of the ⌘V; nil when nothing new goes.
  func pasting() -> ClipboardText? {
    guard let current else {
      return nil
    }
    let count = pasteboard.changeCount()
    guard count != current.seen, !pasteboard.isPrivate(), let text = pasteboard.text(),
      pasteboard.changeCount() == count
    else {
      return nil
    }
    current.seen = count
    return ClipboardText(text)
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
    guard !pasteboard.isPrivate() else {
      return .failure(.marked)
    }
    guard pasteboard.hasText() else {
      return .failure(.nothing)
    }
    guard pasteboard.items() <= 1 else {
      return .failure(.several)
    }
    guard let text = pasteboard.text() else {
      return .failure(.unreadable)
    }
    // A copy made while iOS asked the person is checked again: it may be marked private, or not the one they chose.
    guard pasteboard.changeCount() == count else {
      return .failure(.changed)
    }
    guard !text.isEmpty else {
      return .failure(.nothing)
    }
    guard let copied = ClipboardText(text) else {
      return .failure(.tooLong)
    }
    if marksRead {
      current.seen = count
    }
    return .success(copied)
  }
}
