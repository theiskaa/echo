import EchoFront
import EchoLink

extension Clipboard {
  /// This clipboard as a visit's input reads and writes it.
  var seam: ClipboardSeam {
    ClipboardSeam(
      copied: { [self] asking, files in copied(asking: asking, files: files) },
      again: { [self] in again() },
      writeText: { [self] in write($0) },
      writeFiles: { [self] in write($0) },
      count: { [self] in count }
    )
  }
}
