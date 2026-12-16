import Foundation
import System

extension SavedFolder {
  /// Moves items that arrived whole into the folder, made first when it isn't there, each under its own name or the
  /// first free one after it.
  ///
  /// - Parameters:
  ///   - items: The items, where they arrived.
  ///   - folder: The Mac's folder.
  /// - Returns: Where each item is now: saved in the folder, or where it arrived when it couldn't be.
  public static func save(_ items: [URL], in folder: URL) -> [URL] {
    save(items, in: folder, moving: .live)
  }

  /// Moves items into the folder as ``save(_:in:)`` does, each move made by `moving`.
  static func save(_ items: [URL], in folder: URL, moving: ExclusiveMove) -> [URL] {
    guard let held = held(folder) else {
      return items
    }
    defer { try? held.close() }
    return items.map { item in
      saved(item, into: held, at: folder, moving: moving) ?? item
    }
  }

  // Moves one item in under the first of its names that is free. The name is taken in the same step as the move, so
  // one made by another writer since is passed over for the next, and nothing there is ever replaced.
  private static func saved(_ item: URL, into held: FileDescriptor, at folder: URL, moving: ExclusiveMove) -> URL? {
    let name = item.lastPathComponent
    guard isPlain(name), let source = opened(item.deletingLastPathComponent(), [.directory, .closeOnExec]) else {
      return nil
    }
    defer { try? source.close() }
    for number in 1...FreeName.most {
      let candidate = number == 1 ? name : FreeName.numbered(name, number)
      switch moving.move(name, source, candidate, held) {
      case .moved:
        return folder.appending(path: candidate, directoryHint: .notDirectory)
      case .taken:
        continue
      case .failed:
        return nil
      }
    }
    return nil
  }

  // The folder, made when it isn't there, held open while it is a folder itself and never a link to one elsewhere: each
  // move goes into the folder held, even when its place is given to something else meanwhile.
  private static func held(_ folder: URL) -> FileDescriptor? {
    _ = try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return opened(folder, [.directory, .closeOnExec, .noFollow])
  }

  // A folder opened to move from or into, read without a slash at its end, which would follow a link there.
  private static func opened(_ folder: URL, _ options: FileDescriptor.OpenOptions) -> FileDescriptor? {
    var path = folder.path(percentEncoded: false)
    while path.count > 1, path.hasSuffix("/") {
      path.removeLast()
    }
    return try? FileDescriptor.open(FilePath(path), .readOnly, options: options)
  }
}
