import EchoFront
import EchoLink
import EchoWire

/// This device's clipboard as visits' inputs read and write it. iOS asks the person each time an app reads what
/// another copied, unless it reads inside a paste the person made: so what was copied here is read only inside the
/// stage's own paste, as ⌘V goes to the Mac, and handed on to the ⌘V that follows. Each input reads through a reader of
/// its own (``reader()``), as each input on a Mac reads afresh: a copy one visit sent goes again with the next visit's
/// first ⌘V. Only text goes, never a copy its app marked private, never the same copy twice to one input, and never
/// what that input's Mac copy put here. A copy made on the Mac is written here, which never asks.
final class MobileClipboard {
  // What one input has read: the copy last read or written, by the change count then, and what the person's paste
  // read for its ⌘V.
  private final class Reader {
    var seen: Int?
    var taken: ClipboardText?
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

  /// A reader for a new input, which the person's paste reads for from now on, having read nothing yet.
  ///
  /// - Returns: The input's clipboard.
  func reader() -> ClipboardSeam {
    let reader = Reader()
    current = reader
    let pasteboard = pasteboard
    return ClipboardSeam(
      copiedForPaste: {
        defer { reader.taken = nil }
        return reader.taken.map(ClipboardCopy.text)
      },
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

  /// The person pasted: what was copied since the last copy the input read or wrote is read now, inside their paste,
  /// to go ahead of the ⌘V. A private copy, or one with no text, is never read, and the ⌘V pastes what the Mac holds.
  func pasting() {
    guard let current else {
      return
    }
    let count = pasteboard.changeCount()
    current.taken = nil
    guard count != current.seen else {
      return
    }
    current.seen = count
    guard !pasteboard.isPrivate() else {
      return
    }
    current.taken = pasteboard.text()
      .flatMap(ClipboardText.init)
  }

  /// The person pasted with the system's own paste button, which read `text` itself: it goes ahead of the ⌘V, unless
  /// its copy is marked private, and the copy counts as read, so the next ⌘V doesn't send it again.
  ///
  /// - Parameter text: What the button read.
  func pasting(_ text: String) {
    guard let current else {
      return
    }
    current.seen = pasteboard.changeCount()
    current.taken = pasteboard.isPrivate() ? nil : ClipboardText(text)
  }
}
