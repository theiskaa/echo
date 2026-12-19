import EchoLink
import EchoWire

@testable import EchoFront

/// A clipboard as a visit's input reads it: each copy made on it is handed out at one look, numbered by the looks, and
/// handed out once more after ``ClipboardSeam/again`` with that look's number, while no newer look or write came;
/// where the system asks, a look that may not ask finds only that it would; files and pictures wait for a look that
/// takes them.
@MainActor
final class FakeClipboard {
  private let asks: Bool
  private var made: ClipboardCopy?
  private var handed: ClipboardCopy?
  // How many looks handed a copy out; the number of the last, while no write came since.
  private var looks = 0
  private var looked: Int?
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
      copiedForPaste: { [self] in
        let copy = look(asking: true, files: true)
        return copy.map { PasteCopy($0, number: looks) }
      },
      copiedText: { [self] in
        guard case .text(let text) = look(asking: false, files: false) else {
          return nil
        }
        return text
      },
      again: { [self] number in
        if number == looked {
          made = made ?? handed
        }
      },
      writeText: { [self] in
        written.append($0)
        count += 1
        looked = nil
      },
      writeFiles: { [self] in
        placed.append($0)
        count += 1
        looked = nil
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
    case .text:
      handed = copy
    case .notAllowed, .unusable:
      handed = nil
    }
    made = nil
    looks += 1
    looked = looks
    return copy
  }
}
