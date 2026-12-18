import EchoLink
import EchoTestSupport
import Foundation
import Synchronization

@testable import EchoViewer

/// Where fetched files arrive in memory, unless a folder on the disk is given: they arrive in a tree under `/in`, are
/// kept under `/kept`, and keeping, copying and showing are recorded in order; the clipboard takes them unless told
/// otherwise.
final class FakeBringing: Sendable {
  let tree = FileTree()
  /// What was done, in order: "keep", "copy", "placed", "reveal".
  let events = Recorder<String>()
  /// What went to the clipboard, with the change count it was taken at.
  let copied = Recorder<(files: ClipboardFiles, since: Int)>()
  /// What was shown in Finder.
  let revealed = Recorder<[URL]>()
  /// Whether the clipboard takes what comes, as when nothing was copied here since.
  let takes = Mutex(true)
  /// What comes by itself.
  let alone: BringAlone
  /// Called as what came is about to go on the clipboard, before the clipboard is looked at and its fetch claims it:
  /// nothing unless a test says.
  let beforeClaim = Mutex<@Sendable () -> Void>({})
  /// Called as a folder that came settles, the last of what came to be written: nothing unless a test says.
  let settling = Mutex<@Sendable () -> Void>({})
  /// Where files arrive and are kept on the disk instead, as a Mac keeps them.
  let disk: KeptOnDisk?
  /// Whether where kept items went can be told, as it can't once their folder was renamed meanwhile.
  let placeKnown = Mutex(true)

  /// Creates the fake.
  ///
  /// - Parameters:
  ///   - alone: What comes by itself; anything up to the bound unless said, as on a Mac.
  ///   - disk: Where files arrive and are kept on the disk; in memory unless said.
  init(alone: BringAlone = .anything, onDisk disk: KeptOnDisk? = nil) {
    self.alone = alone
    self.disk = disk
  }

  var bringing: Bringing {
    Bringing(folder: folder, alone: alone) { files, since, claim in
      self.events.record("copy")
      self.copied.record((files, since))
      self.beforeClaim.withLock { $0 }()
      guard self.takes.withLock({ $0 }) else {
        return .newerHere
      }
      guard claim() else {
        return .withdrawn
      }
      self.events.record("placed")
      return .placed
    }
  }

  /// Where fetched files arrive, are kept and are shown.
  var folder: ArrivalFolder {
    let reveal: @Sendable ([URL]) async -> Void = { items in
      self.events.record("reveal")
      self.revealed.record(items)
    }
    if let disk {
      return .disk(
        at: disk.arriving,
        keep: { items in
          self.events.record("keep")
          return disk.keep(items)
        },
        reveal: reveal
      )
    }
    return ArrivalFolder(
      room: { .max },
      arrival: { (self.store(at: "/in"), URL(filePath: "/in")) },
      keep: { items in
        self.events.record("keep")
        guard self.placeKnown.withLock({ $0 }) else {
          return KeptItems(moved: [])
        }
        let kept = URL(filePath: "/kept")
        return KeptItems(moved: items.map { kept.appending(path: $0.lastPathComponent) })
      },
      reveal: reveal,
      clear: {}
    )
  }

  // The tree's store under `root`, which calls ``settling`` as each folder settles.
  private func store(at root: String) -> FileStore {
    var store = tree.store(at: root)
    let settle = store.settle
    store.settle = { path, item, changed in
      if case .folder = item {
        self.settling.withLock { $0 }()
      }
      return settle(path, item, changed)
    }
    return store
  }
}
