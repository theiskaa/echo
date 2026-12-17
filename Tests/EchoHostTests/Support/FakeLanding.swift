import CoreGraphics
import EchoLink
import EchoTestSupport
import Foundation
import Synchronization

@testable import EchoHost

/// Where files land in memory: they arrive in a tree, are kept under `/kept`, a drop the link cut waits under `/held`,
/// files sent to be kept go under `/Downloads/Echo`, the point shows whatever spot the test sets, and keeping, saving,
/// showing and clearing are recorded.
final class FakeLanding: Sendable {
  let tree = FileTree()
  let room = Mutex<Int64?>(Int64.max)
  let under = Mutex(DropSpot(window: 7))
  let kept = Mutex<[[URL]]>([])
  let saved = Mutex<[(items: [URL], folder: URL)]>([])
  let sentSaved = Mutex<[[URL]]>([])
  let revealed = Mutex<[[URL]]>([])
  let cleared = Mutex(0)
  /// Runs as files are kept, while they move.
  let keeping = Mutex<@Sendable () -> Void>({})
  /// The names of items that can't be moved to be kept, which stay where they arrived.
  let stays = Mutex<Set<String>>([])
  /// The names of items sent to be kept that can't be saved, which stay where they were kept.
  let sentStays = Mutex<Set<String>>([])

  var landing: Landing {
    let folder = ArrivalFolder(
      room: { self.room.withLock { $0 } },
      arrival: { (self.tree.store(at: "/arriving"), URL(filePath: "/arriving")) },
      keep: { items in
        self.keeping.withLock { $0 }()
        self.kept.withLock { $0.append(items) }
        let folder = URL(filePath: "/kept")
        let stays = self.stays.withLock { $0 }
        return items.map { stays.contains($0.lastPathComponent) ? $0 : folder.appending(path: $0.lastPathComponent) }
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
      saveSent: { items in
        self.sentSaved.withLock { $0.append(items) }
        let folder = URL(filePath: "/Downloads/Echo")
        let stays = self.sentStays.withLock { $0 }
        return items.map { stays.contains($0.lastPathComponent) ? $0 : folder.appending(path: $0.lastPathComponent) }
      },
      hold: { self.move($0, to: "/held") },
      adopt: { self.move($0, to: "/arriving") }
    )
  }

  private func move(_ folder: URL, to place: String) -> (store: FileStore, folder: URL)? {
    guard tree.move(folder.path(percentEncoded: false), to: place) else {
      return nil
    }
    return (tree.store(at: place), URL(filePath: place))
  }
}
