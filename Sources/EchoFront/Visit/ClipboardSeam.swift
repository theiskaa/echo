import EchoLink
import EchoWire

/// This device's clipboard as a visit's input reads and writes it: a seam, live on the Mac's pasteboard and faked in
/// tests.
package struct ClipboardSeam: Sendable {
  /// What was copied here since the last look, if anything: ``ClipboardCopy/notAllowed`` where reading would ask the
  /// person and `asking` is false; files and pictures only when `files` takes them, as on a paste, otherwise such a
  /// copy waits for a look that does.
  package var copied: @MainActor @Sendable (_ asking: Bool, _ files: Bool) -> ClipboardCopy?
  /// The files or picture handed out last go again at the next look, as they never arrived; unless a newer copy was
  /// looked at since.
  package var again: @MainActor @Sendable () -> Void
  /// Puts text copied on the other Mac here.
  package var writeText: @MainActor @Sendable (ClipboardText) -> Void
  /// Puts files or a picture brought from the other Mac here, never handed out again: whether they went on.
  package var writeFiles: @MainActor @Sendable (ClipboardFiles) -> Bool
  /// The clipboard's change count, which tells a copy made here since.
  package var count: @MainActor @Sendable () -> Int

  /// Creates the clipboard from its parts.
  ///
  /// - Parameters:
  ///   - copied: Looks at what was copied since the last look.
  ///   - again: Hands the files or picture handed out last out once more.
  ///   - writeText: Puts text from the other Mac here.
  ///   - writeFiles: Puts files or a picture from the other Mac here.
  ///   - count: The change count.
  package init(
    copied: @escaping @MainActor @Sendable (_ asking: Bool, _ files: Bool) -> ClipboardCopy?,
    again: @escaping @MainActor @Sendable () -> Void,
    writeText: @escaping @MainActor @Sendable (ClipboardText) -> Void,
    writeFiles: @escaping @MainActor @Sendable (ClipboardFiles) -> Bool,
    count: @escaping @MainActor @Sendable () -> Int
  ) {
    self.copied = copied
    self.again = again
    self.writeText = writeText
    self.writeFiles = writeFiles
    self.count = count
  }
}
