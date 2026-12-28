import EchoFront
import Foundation
import Synchronization

/// Files picked in a system picker, copied into a folder of Echo's own before they go to the Mac: the Files picker
/// lends them only while asked, and the Photos picker hands each over into a place it takes back, so what goes is a
/// copy that stays until it is sent, the folder going with it then.
nonisolated enum PickedCopy {
  /// Copies files the Files picker lent, each read while the picker allows it and once an app or iCloud writing it is
  /// done, so none is copied half written.
  ///
  /// - Parameter urls: The files and folders picked.
  /// - Returns: The copies and their folder; nil when none could be copied.
  @concurrent static func lent(_ urls: [URL]) async -> HandedOver? {
    await copied(urls) { url, into in
      let allowed = url.startAccessingSecurityScopedResource()
      defer {
        if allowed {
          url.stopAccessingSecurityScopedResource()
        }
      }
      try await copy(url, to: into)
    }
  }

  /// Moves files the Photos picker handed over into the folder, as they are already copies of Echo's own.
  ///
  /// - Parameter urls: The originals handed over.
  /// - Returns: The files and their folder; nil when none came.
  @concurrent static func handed(_ urls: [URL]) async -> HandedOver? {
    await copied(urls) { url, into in
      try FileManager.default.moveItem(at: url, to: into)
    }
  }

  /// What a Files picker picked: copied once the picture takes it; nothing for nothing picked.
  ///
  /// - Parameter urls: What was picked.
  /// - Returns: What goes to the picture; nil for nothing.
  @MainActor static func dropped(_ urls: [URL]) -> Dropped? {
    guard let first = urls.first else {
      return nil
    }
    let name = ViewerWords.items(urls.count, named: first.lastPathComponent)
    return .promised(name: name, count: urls.count) { await lent(urls) }
  }

  /// A new folder of Echo's own for picked files, in this launch's folder, so what a launch stopped mid-transfer left
  /// goes as the next begins.
  ///
  /// - Returns: The folder; nil if it can't be made.
  static func folder() -> URL? {
    let folder = LaunchFolder.current
      .appending(path: folderName, directoryHint: .isDirectory)
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    return (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) == nil
      ? nil : folder
  }

  // Each file under its own name into a folder of its own in a new folder, so two of one name both come, those that
  // fail counted as missed. Once the visit they were picked for ended, none goes, and the folder goes with what came.
  private static func copied(_ urls: [URL], _ place: (URL, URL) async throws -> Void) async -> HandedOver? {
    guard let folder = folder() else {
      return nil
    }
    var files: [URL] = []
    for index in urls.indices where !Task.isCancelled {
      let own = folder.appending(path: String(index), directoryHint: .isDirectory)
      let into = own.appending(path: urls[index].lastPathComponent)
      let made = (try? FileManager.default.createDirectory(at: own, withIntermediateDirectories: true)) != nil
      if made, (try? await place(urls[index], into)) != nil {
        files.append(into)
      }
    }
    guard !files.isEmpty, !Task.isCancelled else {
      try? FileManager.default.removeItem(at: folder)
      return nil
    }
    return HandedOver(files: files, folder: folder, missed: urls.count - files.count)
  }

  // Copies a picked item: a file or a package whole, and a plain folder item by item, as reading one waits for no app
  // writing inside it.
  private static func copy(_ item: URL, to place: URL) async throws {
    try Task.checkCancellation()
    let values = try item.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey, .contentModificationDateKey])
    guard values.isDirectory == true, values.isPackage != true else {
      return try await copyOnceWritten(item, to: place)
    }
    let manager = FileManager.default
    try manager.createDirectory(at: place, withIntermediateDirectories: false)
    for name in try manager.contentsOfDirectory(atPath: item.path(percentEncoded: false)) {
      try await copy(item.appending(path: name), to: place.appending(path: name))
    }
    let changed = values.contentModificationDate.map { [FileAttributeKey.modificationDate: $0] } ?? [:]
    try manager.setAttributes(changed, ofItemAtPath: place.path(percentEncoded: false))
  }

  // Once the visit it was picked for ended, the wait for its app, or for iCloud, ends too.
  private static func copyOnceWritten(_ item: URL, to place: URL) async throws {
    let reading = NSFileAccessIntent.readingIntent(with: item)
    // Whether the visit ended is kept beside the coordinator: a cancel that comes before the ask cancels nothing there.
    let asking = Mutex((coordinator: NSFileCoordinator(), isCancelled: false))
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in
        // Only asked for here, and carried out on the queue, so a cancel never waits for the copy.
        asking.withLock { asking in
          guard !asking.isCancelled else {
            return done.resume(throwing: CancellationError())
          }
          asking.coordinator.coordinate(with: [reading], queue: OperationQueue()) { refused in
            done.resume(
              with: Result {
                if let refused {
                  throw refused
                }
                try FileManager.default.copyItem(at: reading.url, to: place)
              }
            )
          }
        }
      }
    } onCancel: {
      asking.withLock { asking in
        asking.isCancelled = true
        asking.coordinator.cancel()
      }
    }
  }

  private static let folderName = "Picked"
}
