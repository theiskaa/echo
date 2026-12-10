import EchoLink
import EchoWire

/// This device's clipboard as a visit's input reads and writes it. iOS asks the person each time an app reads what
/// another copied, unless it reads inside a paste the person made: so what was copied here is read only inside the
/// stage's own paste, as ⌘V goes to the Mac, and handed on to the ⌘V that follows. Only text goes, never a copy its
/// app marked private, never the same copy twice, and never what the Mac's copy put here. A copy made on the Mac is
/// written here, which never asks.
final class MobileClipboard {
  private let changeCount: () -> Int
  private let isPrivate: () -> Bool
  private let read: () -> String?
  private let put: (String) -> Void
  // The copy last read or written, by the change count then.
  private var seen: Int?
  // What the person's paste read, for the ⌘V it goes ahead of.
  private var taken: ClipboardText?

  /// Creates the clipboard over the system's.
  ///
  /// - Parameters:
  ///   - changeCount: The system clipboard's change count, which a copy changes, read without asking.
  ///   - isPrivate: Whether the copy on it is marked private by its app, concealed or transient, read without asking.
  ///   - read: Reads its text, if any; asks the person, but inside their own paste.
  ///   - put: Puts text on it.
  init(
    changeCount: @escaping () -> Int,
    isPrivate: @escaping () -> Bool,
    read: @escaping () -> String?,
    put: @escaping (String) -> Void
  ) {
    self.changeCount = changeCount
    self.isPrivate = isPrivate
    self.read = read
    self.put = put
  }

  /// The person pasted: what was copied since the last copy read or written is read now, inside their paste, to go
  /// ahead of the ⌘V. A private copy, or one with no text, is never read, and the ⌘V pastes what the Mac holds.
  func pasting() {
    let count = changeCount()
    taken = nil
    guard count != seen else {
      return
    }
    seen = count
    guard !isPrivate() else {
      return
    }
    taken = read()
      .flatMap(ClipboardText.init)
  }

  /// What the person's paste read, for its ⌘V, once.
  ///
  /// - Returns: The text, or nil for none.
  func copied() -> ClipboardCopy? {
    defer { taken = nil }
    return taken.map(ClipboardCopy.text)
  }

  /// Puts text copied on the Mac here, never sent back.
  ///
  /// - Parameter text: The text.
  func write(_ text: ClipboardText) {
    put(text.text)
    seen = changeCount()
  }

  /// The change count, which tells a copy made here since.
  var count: Int {
    changeCount()
  }
}
