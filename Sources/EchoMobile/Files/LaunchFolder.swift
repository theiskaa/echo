import Foundation

/// A folder for each launch, in one of Echo's own in the app's temporary folder: the one for copies of what other apps
/// hand Echo and what its pickers lend it, unless another is named, as where files from a Mac arrive. What an earlier
/// launch left there, as when Echo was stopped mid-transfer, goes as the next begins, as nothing uses it any more.
nonisolated enum LaunchFolder {
  /// This launch's folder.
  static var current: URL {
    base.appending(path: launch, directoryHint: .isDirectory)
  }

  /// Removes what earlier launches left beside this launch's folder.
  ///
  /// - Parameter base: Where each launch's folder is.
  /// - Returns: This launch's folder.
  static func swept(in base: URL = base) -> URL {
    let left = (try? FileManager.default.contentsOfDirectory(atPath: base.path(percentEncoded: false))) ?? []
    for name in left where name != launch {
      try? FileManager.default.removeItem(at: base.appending(path: name))
    }
    return base.appending(path: launch, directoryHint: .isDirectory)
  }

  private static var base: URL {
    URL.temporaryDirectory.appending(path: "Handed", directoryHint: .isDirectory)
  }

  private static var launch: String {
    String(ProcessInfo.processInfo.processIdentifier)
  }
}
