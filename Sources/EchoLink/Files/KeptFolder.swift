import Foundation

/// Echo's kept folder, where files handed over stay for as long as ``Keeping`` says, each transfer in a
/// folder of its own named for when it came: an app that took them may read them later by their path.
public enum KeptFolder {
  // Only the person here may look in.
  private static let ownerOnly = 0o700

  /// Moves the items that arrived into a new folder of their own in the kept folder; a folder none of them moved into
  /// goes at once.
  ///
  /// - Parameters:
  ///   - items: The items, where they arrived.
  ///   - root: The kept folder.
  ///   - now: Now, which names the new folder.
  /// - Returns: Where each item is now, in the kept folder or where it arrived if it couldn't be moved, and what was
  ///   moved, for ``forget(_:)``.
  public static func keep(_ items: [URL], in root: URL, now: Date) -> KeptItems {
    guard let folder = folder(in: root, for: now) else {
      return KeptItems(unmoved: items)
    }
    guard let made = KeptItems.Place.at(folder) else {
      LoneRemoval.emptyFolder(folder)
      return KeptItems(unmoved: items)
    }
    var moved: [KeptItems.Place] = []
    let urls = items.map { item in
      let place = folder.appending(path: item.lastPathComponent)
      // What it holds is read where it arrived, before any other app can reach it; an item that can't be read whole
      // stays there.
      guard let tree = KeptItems.Place.tree(item, as: place),
        (try? FileManager.default.moveItem(at: item, to: place)) != nil
      else {
        return item
      }
      moved += tree
      return place
    }
    guard !moved.isEmpty else {
      LoneRemoval.emptyFolder(folder)
      return KeptItems(urls: urls, folder: nil, moved: [])
    }
    return KeptItems(urls: urls, folder: made, moved: moved)
  }

  /// Throws away items ``keep(_:in:now:)`` moved that were never handed over, and the folder it made for them while
  /// nothing else is in it, so they never wait out their time there. Never a whole folder at once: each file that is
  /// still the very one moved, by its device and file number, goes, then each folder moved, and the one made, only
  /// while empty. Whatever has taken a name of theirs since stays, and so does anything put anywhere in them meanwhile,
  /// with the folders that hold it.
  ///
  /// - Parameter kept: What ``keep(_:in:now:)`` said.
  public static func forget(_ kept: KeptItems) {
    for item in kept.moved where KeptItems.Place.at(item.url) == item {
      if item.isFolder {
        LoneRemoval.emptyFolder(item.url)
      } else {
        LoneRemoval.file(item.url)
      }
    }
    if let folder = kept.folder, KeptItems.Place.at(folder.url) == folder {
      LoneRemoval.emptyFolder(folder.url)
    }
  }

  /// Throws away the folders ``Keeping`` says are stale.
  ///
  /// - Parameters:
  ///   - root: The kept folder.
  ///   - now: Now.
  public static func prune(_ root: URL, now: Date) {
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
    guard (try? manager.createDirectory(at: root, withIntermediateDirectories: true, attributes: attributes)) != nil
    else {
      return nil
    }
    let name = Self.name(for: now)
    for number in 1...FreeName.most {
      let candidate = number == 1 ? name : FreeName.numbered(name, number)
      let folder = root.appending(path: candidate, directoryHint: .isDirectory)
      if (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)) != nil {
        return folder
      }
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
