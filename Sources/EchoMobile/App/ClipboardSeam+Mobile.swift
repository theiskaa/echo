import EchoFront

extension ClipboardSeam {
  /// This device's clipboard as a visit's input reads and writes it: text read inside the person's own paste, text
  /// copied on the Mac written, and nothing read as control begins, as that would ask.
  ///
  /// - Parameter clipboard: The clipboard.
  /// - Returns: The seam over it.
  static func mobile(_ clipboard: MobileClipboard) -> ClipboardSeam {
    ClipboardSeam(
      copiedForPaste: { clipboard.copied() },
      copiedText: { nil },
      again: {},
      writeText: { clipboard.write($0) },
      writeFiles: { _ in false },
      count: { clipboard.count }
    )
  }
}
