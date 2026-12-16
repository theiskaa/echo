import Foundation

extension SavedFolder {
  /// Moves items that arrived whole into the folder, made first when it isn't there, each under its own name or the
  /// first free one after it.
  ///
  /// - Parameters:
  ///   - items: The items, where they arrived.
  ///   - folder: The Mac's folder.
  /// - Returns: Where each item is now: saved in the folder, or where it arrived when it couldn't be.
  public static func save(_ items: [URL], in folder: URL) -> [URL] {
    guard made(folder) else {
      return items
    }
    return items.map { item in
      saved(item, in: folder) ?? item
    }
  }

  // Moves one item in under the first of its names that is free: one taken since it was looked at is passed over too,
  // as nothing there is ever replaced.
  private static func saved(_ item: URL, in folder: URL) -> URL? {
    let name = item.lastPathComponent
    guard isPlain(name) else {
      return nil
    }
    for number in 1...FreeName.most {
      let candidate = number == 1 ? name : FreeName.numbered(name, number)
      let place = folder.appending(path: candidate, directoryHint: .notDirectory)
      guard !taken(place) else {
        continue
      }
      guard isFolder(folder) else {
        return nil
      }
      if (try? FileManager.default.moveItem(at: item, to: place)) != nil {
        return place
      }
      guard taken(place) else {
        return nil
      }
    }
    return nil
  }

  // Makes the folder when it isn't there, and says whether it is a folder itself: never a link to one elsewhere.
  private static func made(_ folder: URL) -> Bool {
    _ = try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return isFolder(folder)
  }

  // Whether a place is a folder itself, never a link to one: read again just before each move, so the folder made a
  // link since it was made is never moved into.
  private static func isFolder(_ place: URL) -> Bool {
    attributes(of: place)?[.type] as? FileAttributeType == .typeDirectory
  }

  // Whether something is at a place, a link that leads nowhere too.
  private static func taken(_ place: URL) -> Bool {
    attributes(of: place) != nil
  }

  // What is at a place itself, never what a link there leads to: the path read without a slash at its end, which would
  // follow one.
  private static func attributes(of place: URL) -> [FileAttributeKey: Any]? {
    var path = place.path(percentEncoded: false)
    while path.count > 1, path.hasSuffix("/") {
      path.removeLast()
    }
    return try? FileManager.default.attributesOfItem(atPath: path)
  }
}
