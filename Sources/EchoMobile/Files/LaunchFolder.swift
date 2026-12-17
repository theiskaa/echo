import Foundation

/// Echo's own folder for copies of what other apps hand it and what its pickers lend it, in the app's temporary
/// folder, one for each launch: what an earlier launch left there, as when Echo was stopped mid-transfer, goes as the
/// next begins, as nothing of it is sent any more.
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
