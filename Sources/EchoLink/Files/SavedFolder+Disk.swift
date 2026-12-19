import Foundation
import System

extension SavedFolder {
  /// Moves items that arrived whole into the folder, made first when it isn't there, each under its own name or the
  /// first free one after it; items a link in them names at the top go in together, in one folder (``together(_:)``).
  ///
  /// - Parameters:
  ///   - items: The items, where they arrived.
  ///   - folder: The Mac's folder.
  /// - Returns: Those saved, where they are now in the folder when that can be told for sure, and those left where
  ///   they arrived.
  public static func save(_ items: [URL], in folder: URL) -> KeptItems {
    save(items, in: folder, moving: .live)
  }

  /// Moves items into the folder as ``save(_:in:)`` does, each move made by `moving`. Where the saved items are is
  /// read from the folder held, once they moved: one moved or swapped for another meanwhile still says where they
  /// are, and when that can't be told for sure, those saved are reported in neither list, never at a place that may
  /// hold something else nor as left where they arrived, which no longer holds them.
  static func save(_ items: [URL], in folder: URL, moving: ExclusiveMove) -> KeptItems {
    let items = together(items)
    guard let held = held(folder) else {
      return KeptItems(moved: [], left: items)
    }
    defer { try? held.close() }
    let names = items.map { saved($0, into: held, moving: moving) }
    guard names.contains(where: { $0 != nil }) else {
      return KeptItems(moved: [], left: items)
    }
    guard let place = moving.place(held) else {
      let left = items.indices.filter { names[$0] == nil }
        .map { items[$0] }
      return KeptItems(moved: [], left: left)
    }
    return KeptItems(items, movedTo: names.map { $0.map { place.appending(path: $0, directoryHint: .notDirectory) } })
  }

  // Moves one item in under the first of its names that is free, and says which. The name is taken in the same step as
  // the move, so one made by another writer since is passed over for the next, and nothing there is ever replaced.
  private static func saved(_ item: URL, into held: FileDescriptor, moving: ExclusiveMove) -> String? {
    let name = item.lastPathComponent
    guard isPlain(name), let source = opened(item.deletingLastPathComponent(), [.directory, .closeOnExec]) else {
      return nil
    }
    defer { try? source.close() }
    for number in 1...FreeName.most {
      let candidate = number == 1 ? name : FreeName.numbered(name, number)
      switch moving.move(name, source, candidate, held) {
      case .moved:
        return candidate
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
