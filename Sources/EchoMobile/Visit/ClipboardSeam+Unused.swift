import EchoFront

extension ClipboardSeam {
  /// The clipboard of a device that only watches: nothing is read from it, and nothing is written to it.
  static var unused: ClipboardSeam {
    ClipboardSeam(
      copiedForPaste: { nil },
      copiedText: { nil },
      again: {},
      writeText: { _ in },
      writeFiles: { _ in false },
      count: { 0 }
    )
  }
}
