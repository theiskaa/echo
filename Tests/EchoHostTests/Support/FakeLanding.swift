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

  var landing: Landing {
    let folder = ArrivalFolder(
      room: { self.room.withLock { $0 } },
      arrival: { (self.tree.store(at: "/arriving"), URL(filePath: "/arriving")) },
      keep: { items in
        self.keeping.withLock { $0 }()
        self.kept.withLock { $0.append(items) }
        let folder = URL(filePath: "/kept")
        return items.map { folder.appending(path: $0.lastPathComponent) }
      },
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
      forget: { items in self.forgotten.withLock { $0.append(items) } }
    )
  }

  private func move(_ folder: URL, to place: String) -> (store: FileStore, folder: URL)? {
    guard tree.move(folder.path(percentEncoded: false), to: place) else {
      return nil
    }
    return (tree.store(at: place), URL(filePath: place))
  }
}
