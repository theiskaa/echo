import CoreGraphics
import EchoLink
import EchoTestSupport
import Foundation
import Synchronization

@testable import EchoHost

/// Where files land in memory: they arrive in a tree, are kept under `/kept`, a drop the link cut waits under `/held`,
/// the point shows whatever spot the test sets, and keeping, forgetting, saving, showing and clearing are recorded.
final class FakeLanding: Sendable {
  let tree = FileTree()
  let room = Mutex<Int64?>(Int64.max)
  let under = Mutex(DropSpot(window: 7))
  let kept = Mutex<[[URL]]>([])
  let forgotten = Mutex<[[URL]]>([])
  let saved = Mutex<[(items: [URL], folder: URL)]>([])
  let revealed = Mutex<[[URL]]>([])
  let cleared = Mutex(0)
  /// Runs as files are kept, while they move.
  let keeping = Mutex<@Sendable () -> Void>({})
  /// The names of items that can't be moved to be kept, which stay where they arrived.
  let stays = Mutex<Set<String>>([])

  var landing: Landing {
    let folder = ArrivalFolder(
      room: { self.room.withLock { $0 } },
      arrival: { (self.tree.store(at: "/arriving"), URL(filePath: "/arriving")) },
      keep: { self.keep($0) },
      reveal: { items in self.revealed.withLock { $0.append(items) } },
      clear: { self.cleared.withLock { $0 += 1 } }
    )
    return Landing(
      folder: folder,
      spot: { _ in self.under.withLock { $0 } },
      save: { items, folder in
        self.saved.withLock { $0.append((items, folder)) }
        return items.first?.lastPathComponent
      },
      hold: { self.move($0, to: "/held") },
      adopt: { self.move($0, to: "/arriving") },
      keep: { KeptItems(unmoved: self.keep($0)) },
      forget: { kept in self.forgotten.withLock { $0.append(kept.urls) } }
    )
  }

  // Where each item is once kept: under `/kept`, but for those that stay where they arrived.
  private func keep(_ items: [URL]) -> [URL] {
    keeping.withLock { $0 }()
    kept.withLock { $0.append(items) }
    let folder = URL(filePath: "/kept")
    let stays = stays.withLock { $0 }
    return items.map { stays.contains($0.lastPathComponent) ? $0 : folder.appending(path: $0.lastPathComponent) }
  }

  private func move(_ folder: URL, to place: String) -> (store: FileStore, folder: URL)? {
    guard tree.move(folder.path(percentEncoded: false), to: place) else {
      return nil
    }
    return (tree.store(at: place), URL(filePath: place))
  }
}
