import EchoLink
import EchoTestSupport
import Foundation
import Synchronization

@testable import EchoViewer

/// Where fetched files arrive in memory: they arrive in a tree under `/in`, are kept under `/kept`, and keeping,
/// copying and showing are recorded in order; the clipboard takes them unless told otherwise.
final class FakeBringing: Sendable {
  let tree = FileTree()
  /// What was done, in order: "keep", "copy", "placed", "reveal".
  let events = Recorder<String>()
  /// What went to the clipboard, with the change count it was taken at.
  let copied = Recorder<(files: ClipboardFiles, since: Int)>()
  /// Whether the clipboard takes what comes, as when nothing was copied here since.
  let takes = Mutex(true)
  /// What comes by itself.
  let alone: BringAlone
  /// Called as what came is about to go on the clipboard, before its fetch claims it: nothing unless a test says.
  let beforeClaim = Mutex<@Sendable () -> Void>({})

  /// Creates the fake.
  ///
  /// - Parameter alone: What comes by itself; anything up to the bound unless said, as on a Mac.
  init(alone: BringAlone = .anything) {
    self.alone = alone
  }

  var bringing: Bringing {
    let folder = ArrivalFolder(
      room: { .max },
      arrival: { (self.tree.store(at: "/in"), URL(filePath: "/in")) },
      keep: { items in
        self.events.record("keep")
        let kept = URL(filePath: "/kept")
        return items.map { kept.appending(path: $0.lastPathComponent) }
      },
      reveal: { _ in self.events.record("reveal") },
      clear: {}
    )
    return Bringing(folder: folder, alone: alone) { files, since, claim in
      self.events.record("copy")
      self.copied.record((files, since))
      guard self.takes.withLock({ $0 }) else {
        return .newerHere
      }
      self.beforeClaim.withLock { $0 }()
      guard claim() else {
        return .withdrawn
      }
      self.events.record("placed")
      return .placed
    }
  }
}
