import Foundation
import System

/// Echo's kept folder, where files handed over stay for as long as ``Keeping`` says, each transfer in a
/// folder of its own named for when it came: an app that took them may read them later by their path. Echo never
/// takes back what it moved there: a paste that didn't go on the clipboard leaves its items there too, as do those kept
/// before one of theirs that couldn't be, and ``prune`` throws them away with the rest once their time is up.
public enum KeptFolder {
  // Only the person here may look in.
  private static let ownerOnly = 0o700

  /// Moves the items that arrived into a new folder of their own in the kept folder.
  ///
  /// - Parameters:
  ///   - items: The items, where they arrived.
  ///   - root: The kept folder.
  ///   - now: Now, which names the new folder.
  /// - Returns: Those moved, where they are now in the kept folder, and those left where they arrived, every one
  ///   when the new folder can't be made. One moved stays moved when a later one can't be; a new folder nothing
  ///   moved into goes, so it never stands for the newest transfer when ``prune`` judges what is stale.
  public static func keep(_ items: [URL], in root: URL, now: Date) -> KeptItems {
    guard let folder = folder(in: root, for: now) else {
      return KeptItems(moved: [], left: items)
    }
    let places = items.map { item -> URL? in
      let place = folder.appending(path: item.lastPathComponent)
      return (try? FileManager.default.moveItem(at: item, to: place)) == nil ? nil : place
    }
    let kept = KeptItems(items, movedTo: places)
    if kept.moved.isEmpty {
      // Waits out a prune at work, 34 ms at 16,000 kept files on an M5 Pro, and only when nothing could be moved.
      holding(root, waits: true) {
        try? FileManager.default.removeItem(at: folder)
      }
    }
    return kept
  }

  /// Throws away the folders ``Keeping`` says are stale, unless another prune is at work in the kept folder, in this
  /// copy of Echo or another, and leaves them to it.
  ///
  /// - Parameters:
  ///   - root: The kept folder.
  ///   - now: Now.
  public static func prune(_ root: URL, now: Date) {
    holding(root, waits: false) {
      throwAwayStale(root, now: now)
    }
  }

  // Runs `body` holding the kept folder's lock, which each prune and each removal of a transfer's empty folder takes,
  // in this copy of Echo or another: without it, a folder a prune listed could go and a transfer make a new one under
  // its name in the same second, which the prune then throws away. Without waiting, it does nothing while another
  // holds the lock; on a disk that can't lock, it runs unlocked, as before there was a lock.
  private static func holding(_ root: URL, waits: Bool, _ body: () -> Void) {
    let path = FilePath(root.path(percentEncoded: false))
    guard let held = try? FileDescriptor.open(path, .readOnly, options: [.directory, .closeOnExec]) else {
      return
    }
    defer { try? held.close() }
    guard flock(held.rawValue, waits ? LOCK_EX : LOCK_EX | LOCK_NB) == 0 || errno != EWOULDBLOCK else {
      return
    }
    body()
  }

  private static func throwAwayStale(_ root: URL, now: Date) {
    let keys: Set<URLResourceKey> = [.creationDateKey, .isDirectoryKey]
    let listed = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: Array(keys))
    let folders = listed ?? []
    let kept = folders.compactMap { folder -> Keeping.Kept? in
      guard let values = try? folder.resourceValues(forKeys: keys), values.isDirectory == true,
        let made = values.creationDate
      else {
        return nil
      }
      return Keeping.Kept(name: folder.lastPathComponent, made: made, bytes: bytes(in: folder))
    }
    for name in Keeping.stale(kept, now: now) {
      try? FileManager.default.removeItem(at: root.appending(path: name, directoryHint: .isDirectory))
    }
  }

  // A new folder named for the moment, numbered as Finder numbers a copy when one of that name is there.
  private static func folder(in root: URL, for now: Date) -> URL? {
    let manager = FileManager.default
    let attributes: [FileAttributeKey: Any] = [.posixPermissions: ownerOnly]
    do {
      try manager.createDirectory(at: root, withIntermediateDirectories: true, attributes: attributes)
      for name in FreeName.candidates(Self.name(for: now)) {
        let folder = root.appending(path: name, directoryHint: .isDirectory)
        do {
          try manager.createDirectory(at: folder, withIntermediateDirectories: false)
          return folder
        } catch CocoaError.fileWriteFileExists {
          continue
        }
      }
    } catch {
      Log.files.notice("A folder for kept files couldn't be made: \(error.logged, privacy: .public)")
    }
    return nil
  }

  // As a screenshot is named, so the path an app was handed says when it came: "2026-12-04 at 10.31.05".
  private static func name(for now: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyy-MM-dd 'at' HH.mm.ss"
    return formatter.string(from: now)
  }

  // The room the files in a folder take on disk.
  private static func bytes(in folder: URL) -> UInt64 {
    let key = URLResourceKey.totalFileAllocatedSizeKey
    let items = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [key])
    var total: UInt64 = 0
    while let item = items?.nextObject() as? URL {
      let size = (try? item.resourceValues(forKeys: [key]))?.totalFileAllocatedSize ?? 0
      let (sum, over) = total.addingReportingOverflow(UInt64(max(0, size)))
      total = over ? .max : sum
    }
    return total
  }
}
