import EchoLink
import EchoWire

/// This device's clipboard as a visit's input reads and writes it: a seam, which each front end gives as its device
/// allows and tests fake. It is read two ways: for a ⌘V, which may ask the person and takes files, and as control
/// begins, which never asks and takes text alone.
package struct ClipboardSeam: Sendable {
  /// What was copied here since the last look, for a ⌘V, if anything: reading may ask the person, and files and
  /// pictures are taken, which may take a moment where another app hands them over.
  package var copiedForPaste: @MainActor @Sendable () async -> PasteCopy?
  /// Text copied here since the last look, as control begins: none where reading would ask the person, and files or a
  /// picture copied wait for a ⌘V.
  package var copiedText: @MainActor @Sendable () -> ClipboardText?
  /// The files or picture handed out by a number go again at the next look, as they never arrived; unless they are no
  /// longer the last handed out, or a newer copy was looked at since.
  package var again: @MainActor @Sendable (_ number: Int) -> Void
  /// Puts text copied on the other Mac here.
  package var writeText: @MainActor @Sendable (ClipboardText) -> Void
  /// Puts files or a picture brought from the other Mac here, never handed out again: whether they went on.
  package var writeFiles: @MainActor @Sendable (ClipboardFiles) -> Bool
  /// The clipboard's change count, which tells a copy made here since.
  package var count: @MainActor @Sendable () -> Int
  /// Whether the clipboard can be written now: not while the device keeps it from this app, as in the background or
  /// locked.
  package var writable: @MainActor @Sendable () -> Bool

  /// Creates the clipboard from its parts.
  ///
  /// - Parameters:
  ///   - copiedForPaste: Looks at what was copied since the last look, for a ⌘V.
  ///   - copiedText: Looks at text copied since the last look, without asking.
  ///   - again: Hands the files or picture handed out by a number out once more.
  ///   - writeText: Puts text from the other Mac here.
  ///   - writeFiles: Puts files or a picture from the other Mac here.
  ///   - count: The change count.
  ///   - writable: Whether it can be written now; always, unless said.
  package init(
    copiedForPaste: @escaping @MainActor @Sendable () async -> PasteCopy?,
    copiedText: @escaping @MainActor @Sendable () -> ClipboardText?,
    again: @escaping @MainActor @Sendable (_ number: Int) -> Void,
    writeText: @escaping @MainActor @Sendable (ClipboardText) -> Void,
    writeFiles: @escaping @MainActor @Sendable (ClipboardFiles) -> Bool,
    count: @escaping @MainActor @Sendable () -> Int,
    writable: @escaping @MainActor @Sendable () -> Bool = { true }
  ) {
    self.copiedForPaste = copiedForPaste
    self.copiedText = copiedText
    self.again = again
    self.writeText = writeText
    self.writeFiles = writeFiles
    self.count = count
    self.writable = writable
  }
}
