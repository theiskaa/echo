import EchoLink
import EchoWire

@testable import EchoFront

/// A clipboard as a visit's input reads it: each copy made on it is handed out at one look, and files or a picture
/// handed out once more after ``ClipboardSeam/again``; where the system asks, a look that may not ask finds only that
/// it would; files and pictures wait for a look that takes them.
@MainActor
final class FakeClipboard {
  private let asks: Bool
  private var made: ClipboardCopy?
  private var handed: ClipboardCopy?
  /// The text written on it so far, as copies made on the other Mac land here.
  private(set) var written: [ClipboardText] = []
  /// The files and pictures written on it so far.
  private(set) var placed: [ClipboardFiles] = []
  /// Whether it can be written now: unless a test says.
  var writable = true
  /// Its change count, which each copy and each write moves on.
  private(set) var count = 0

  /// A clipboard with nothing copied.
  ///
  /// - Parameter asks: Whether the system asks the person before Echo reads it.
  init(asks: Bool = false) {
    self.asks = asks
  }

  /// The person copies here.
  ///
  /// - Parameter copy: What they copied.
  func copy(_ copy: ClipboardCopy) {
    made = copy
    count += 1
  }

  /// The clipboard as the input reads and writes it.
  var seam: ClipboardSeam {
    ClipboardSeam(
      copiedForPaste: { [self] in look(asking: true, files: true) },
      copiedText: { [self] in
        guard case .text(let text) = look(asking: false, files: false) else {
          return nil
        }
        return text
      },
      again: { [self] in made = made ?? handed },
      writeText: { [self] in
        written.append($0)
        count += 1
      },
      writeFiles: { [self] in
        placed.append($0)
        count += 1
        return true
      },
      count: { [self] in count },
      writable: { [self] in writable }
    )
  }

  private func look(asking: Bool, files: Bool) -> ClipboardCopy? {
    guard let copy = made else {
      return nil
    }
    guard asking || !asks else {
      return .notAllowed
    }
    switch copy {
    case .files, .picture:
      guard files else {
        return nil
      }
      handed = copy
    case .text, .notAllowed, .unusable:
      handed = nil
    }
    made = nil
    return copy
  }
}
