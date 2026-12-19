import Foundation

/// The drag pasteboard as a session reads it: what a drag on this Mac carries. Read only when the viewer presses its
/// primary button, for the count to compare with, and when its pointer then leaves the picture: a seam, live through
/// `NSPasteboard` and faked in tests.
struct DragLook: Sendable {
  /// What the drag pasteboard names now.
  struct Named: Sendable, Equatable {
    /// Its change count: a drag begun since a press changes it.
    var count: Int
    /// The file URLs it names, in its order; what else it carries, as text or a web link, isn't offered.
    var files: [URL]
    /// How many of its items are promised files, which name nothing to fetch.
    var promises: Int
  }

  /// The change count now.
  var count: @Sendable () async -> Int
  /// What it names now.
  var named: @Sendable () async -> Named

  /// What a drag pasteboard names, read whole: its count, its items, then its count again. A drag begun while it was
  /// read may have mixed its items with the last one's, so it names nothing, at the count it moved to.
  ///
  /// - Parameters:
  ///   - count: Its change count now.
  ///   - items: The file URLs it names, and how many of its items are promised files.
  /// - Returns: What it names.
  static func read(count: () -> Int, items: () -> (files: [URL], promises: Int)) -> Named {
    let before = count()
    let (files, promises) = items()
    let after = count()
    guard after == before else {
      return Named(count: after, files: [], promises: 0)
    }
    return Named(count: before, files: files, promises: promises)
  }
}
