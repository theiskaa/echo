import CoreGraphics
import EchoLink
import EchoTestSupport
import Foundation
import Synchronization

@testable import EchoHost

/// Where files land in memory, unless a folder on the disk is given for them to arrive and be kept in: they arrive in a
/// tree, are kept under `/kept`, a drop the link cut waits under `/held`, files sent to be kept go under
/// `/Downloads/Echo`, or where it can't be told, the point shows whatever spot the test sets, and keeping, saving,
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
  /// The names of items that can't be saved into the folder under a drop, which stay where they were kept.
  let saveStays = Mutex<Set<String>>([])
  /// The names of items sent to be kept that can't be saved, which stay where they were kept.
  let sentStays = Mutex<Set<String>>([])
  /// The names of items sent to be kept that are saved where it can't be told for sure, as in a folder renamed
  /// meanwhile.
  let sentUnplaced = Mutex<Set<String>>([])
  /// Where files arrive and are kept on the disk instead, as a Mac keeps them.
  let disk: KeptOnDisk?

  /// Creates the fake.
  ///
  /// - Parameter disk: Where files arrive and are kept on the disk; in memory unless said.
  init(onDisk disk: KeptOnDisk? = nil) {
    self.disk = disk
  }

  var landing: Landing {
    Landing(
      folder: folder,
      spot: { _ in self.under.withLock { $0 } },
      save: { items, folder in
        self.saved.withLock { $0.append((items, folder)) }
        return Self.moved(items, to: folder, but: self.saveStays.withLock { $0 })
      },
      saveSent: { items in
        self.sentSaved.withLock { $0.append(items) }
        let folder = URL(filePath: "/Downloads/Echo")
        let unplaced = self.sentUnplaced.withLock { $0 }
        let placed = items.filter { !unplaced.contains($0.lastPathComponent) }
        return Self.moved(placed, to: folder, but: self.sentStays.withLock { $0 })
      },
      hold: { self.move($0, to: "/held") },
      adopt: { self.move($0, to: "/arriving") }
    )
  }

  private var folder: ArrivalFolder {
    let reveal: @Sendable ([URL]) async -> Void = { items in self.revealed.withLock { $0.append(items) } }
    let cleared: @Sendable () -> Void = { self.cleared.withLock { $0 += 1 } }
    if let disk {
      return .disk(
        at: disk.arriving,
        keep: { items in
          self.kept.withLock { $0.append(items) }
          return disk.keep(items)
        },
        reveal: reveal,
        cleared: cleared
      )
    }
    return ArrivalFolder(
      room: { self.room.withLock { $0 } },
      arrival: { (self.tree.store(at: "/arriving"), URL(filePath: "/arriving")) },
      keep: { items in
        self.keeping.withLock { $0 }()
        self.kept.withLock { $0.append(items) }
        let folder = URL(filePath: "/kept")
        return Self.moved(items, to: folder, but: self.stays.withLock { $0 })
      },
      reveal: reveal,
      clear: cleared
    )
  }

  // Each item moved into the folder, but those named in `stays`, which are left where they were.
  private static func moved(_ items: [URL], to folder: URL, but stays: Set<String>) -> KeptItems {
    let places = items.map { stays.contains($0.lastPathComponent) ? nil : folder.appending(path: $0.lastPathComponent) }
    return KeptItems(items, movedTo: places)
  }

  private func move(_ folder: URL, to place: String) -> (store: FileStore, folder: URL)? {
    guard tree.move(folder.path(percentEncoded: false), to: place) else {
      return nil
    }
    return (tree.store(at: place), URL(filePath: place))
  }
}
