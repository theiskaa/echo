import AppKit
import EchoFront

/// What was dropped on the picture, as files on this Mac: file URLs as they are, and promised files, as Photos and Mail
/// hand over what is dragged from them, received into a folder of Echo's own in the temporary folder, which goes once
/// they are sent. Only what was dropped is read, and only at the drop.
enum DropReader {
  // How long an app has to hand over what it promised: Photos can take seconds to export.
  private static let patience = Duration.seconds(60)

  /// What was let go on a dragging pasteboard: its file URLs, or else the files its promises hand over.
  ///
  /// - Parameters:
  ///   - pasteboard: The dragging pasteboard.
  ///   - pause: Waits for a while, or throws once cancelled; the real clock unless given.
  /// - Returns: The drop; nil when it holds neither.
  static func dropped(
    on pasteboard: NSPasteboard,
    pause: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
  ) -> Dropped? {
    let files = files(on: pasteboard)
    guard files.isEmpty else {
      return .files(files)
    }
    let promises = promises(on: pasteboard)
    guard !promises.isEmpty else {
      return nil
    }
    // A promise names its files only once they are asked for.
    return .promised(name: ViewerWords.items(promises.count), count: promises.count) {
      await handOver(promises, pause: pause)
    }
  }

  private static func files(on pasteboard: NSPasteboard) -> [URL] {
    let options: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]
    return pasteboard.readObjects(forClasses: [NSURL.self], options: options) as? [URL] ?? []
  }

  private static func promises(on pasteboard: NSPasteboard) -> [NSFilePromiseReceiver] {
    pasteboard.readObjects(forClasses: [NSFilePromiseReceiver.self]) as? [NSFilePromiseReceiver] ?? []
  }

  // Waits for the app to hand promised files over into a new folder of Echo's own; nil when none came.
  private static func handOver(
    _ promises: [NSFilePromiseReceiver],
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async -> HandedOver? {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "Echo Promised", directoryHint: .isDirectory)
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    guard (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) != nil else {
      return nil
    }
    let (results, result) = AsyncStream<URL?>.makeStream()
    let queue = OperationQueue()
    for promise in promises {
      promise.receivePromisedFiles(atDestination: folder, options: [:], operationQueue: queue) { @Sendable url, error in
        result.yield(error == nil ? url : nil)
      }
    }
    // Unstructured: ends the wait if an app never hands over what it promised; cancelled once everything came.
    let patience = Task {
      try? await pause(Self.patience)
      result.finish()
    }
    // An older promise may name several files once they are asked for, so they are counted as they come.
    let (files, missed) = await HandedOver.gather(results) {
      promises.reduce(0) { $0 + max(1, $1.fileNames.count) }
    }
    patience.cancel()
    guard !files.isEmpty else {
      try? FileManager.default.removeItem(at: folder)
      return nil
    }
    return HandedOver(files: files, folder: folder, missed: missed)
  }
}
