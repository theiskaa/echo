import EchoFront
import EchoLink

extension ClipboardSeam {
  /// This Mac's clipboard as a visit's input reads and writes it.
  ///
  /// - Parameter clipboard: The clipboard: the general pasteboard's unless a test names another.
  /// - Returns: The seam over it.
  static func live(_ clipboard: Clipboard = Clipboard(skipsCurrent: false)) -> ClipboardSeam {
    ClipboardSeam(
      copied: { asking, files in clipboard.copied(asking: asking, files: files) },
      again: { clipboard.again() },
      writeText: { clipboard.write($0) },
      writeFiles: { clipboard.write($0) },
      count: { clipboard.count }
    )
  }
}
