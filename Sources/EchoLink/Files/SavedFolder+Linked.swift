import Foundation

extension SavedFolder {
  /// The items to save, as they are; or, when a link in them points through the top to an item there by its name, one
  /// new folder in their place, named as the first, holding them all under their own names. Saved apart, an item given
  /// a free name for one already taken would leave such a link pointing at whatever has that name there.
  ///
  /// - Parameter items: The items, where they arrived, side by side in a folder of Echo's own.
  /// - Returns: What to save; those that couldn't be moved into the new folder are beside it.
  public static func together(_ items: [URL]) -> [URL] {
    guard let first = items.first, items.contains(where: linksThroughTop) else {
      return items
    }
    let folder = first.deletingLastPathComponent()
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
      .appending(path: first.lastPathComponent, directoryHint: .isDirectory)
    guard (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else {
      return items
    }
    let left = items.filter { item in
      (try? FileManager.default.moveItem(at: item, to: folder.appending(path: item.lastPathComponent))) == nil
    }
    return [folder] + left
  }

  /// Whether a link `depth` folders below the top, holding `target`, points through the top by a name there, or above
  /// it: what it reaches then depends on the names at the top. One that points from the root of the disk never does.
  ///
  /// - Parameters:
  ///   - target: What the link holds.
  ///   - depth: How many folders it is in below the top.
  /// - Returns: Whether it does.
  static func namesTop(_ target: String, depth: Int) -> Bool {
    guard !target.hasPrefix("/") else {
      return false
    }
    var level = depth
    for part in target.split(separator: "/") where part != "." {
      if part == ".." {
        level -= 1
        guard level >= 0 else {
          return true
        }
      } else if level == 0 {
        return true
      } else {
        level += 1
      }
    }
    return level == 0
  }

  // Whether the item, or a link anywhere in it, points through the top by a name there. Links met are never followed.
  private static func linksThroughTop(_ item: URL) -> Bool {
    let manager = FileManager.default
    if let target = try? manager.destinationOfSymbolicLink(atPath: item.path(percentEncoded: false)) {
      return namesTop(target, depth: 0)
    }
    guard let walk = manager.enumerator(at: item, includingPropertiesForKeys: [.isSymbolicLinkKey]) else {
      return false
    }
    for case let url as URL in walk {
      guard (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink == true,
        let target = try? manager.destinationOfSymbolicLink(atPath: url.path(percentEncoded: false))
      else {
        continue
      }
      if namesTop(target, depth: walk.level) {
        return true
      }
    }
    return false
  }
}
