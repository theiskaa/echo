import AppKit
import EchoFront
import EchoLink

extension ClipboardSeam {
  /// This Mac's clipboard as a visit's input reads and writes it.
  ///
  /// - Parameter clipboard: The clipboard: the general pasteboard's unless a test names another.
  /// - Returns: The seam over it.
  static func live(_ clipboard: Clipboard = Clipboard(skipsCurrent: false)) -> ClipboardSeam {
    ClipboardSeam(
      copiedForPaste: {
        guard let copy = clipboard.copied(asking: true, files: true) else {
          return nil
        }
        // The paste pastes nothing, which the person hears, as for any paste that can't be made; the note over the
        // picture says why.
        if case .unusable = copy {
          NSSound.beep()
        }
        // By the look that read it, which a paste that never got there gives back.
        return PasteCopy(copy, number: clipboard.lastLook ?? 0)
      },
      copiedText: {
        guard case .text(let text) = clipboard.copied(asking: false, files: false) else {
          return nil
        }
        return text
      },
      again: { clipboard.again($0) },
      writeText: { clipboard.write($0) },
      writeFiles: { clipboard.write($0) },
      count: { clipboard.count }
    )
  }
}
