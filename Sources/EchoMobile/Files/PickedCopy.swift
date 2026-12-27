import EchoFront
import Foundation

/// Files picked in a system picker, copied into a folder of Echo's own before they go to the Mac: the Files picker
/// lends them only while asked, and the Photos picker hands each over into a place it takes back, so what goes is a
/// copy that stays until it is sent, the folder going with it then.
nonisolated enum PickedCopy {
  /// Copies files the Files picker lent, each read while the picker allows it.
  ///
  /// - Parameter urls: The files and folders picked.
  /// - Returns: The copies and their folder; nil when none could be copied.
  @concurrent static func lent(_ urls: [URL]) async -> HandedOver? {
    copied(urls) { url, into in
      let allowed = url.startAccessingSecurityScopedResource()
      defer {
        if allowed {
          url.stopAccessingSecurityScopedResource()
        }
      }
      try FileManager.default.copyItem(at: url, to: into)
    }
  }

  /// Moves files the Photos picker handed over into the folder, as they are already copies of Echo's own.
  ///
  /// - Parameter urls: The originals handed over.
  /// - Returns: The files and their folder; nil when none came.
  @concurrent static func handed(_ urls: [URL]) async -> HandedOver? {
    copied(urls) { url, into in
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
  private static func copied(_ urls: [URL], _ place: (URL, URL) throws -> Void) -> HandedOver? {
    guard let folder = folder() else {
      return nil
    }
    let files = urls.indices.compactMap { index -> URL? in
      guard !Task.isCancelled else {
        return nil
      }
      let own = folder.appending(path: String(index), directoryHint: .isDirectory)
      let into = own.appending(path: urls[index].lastPathComponent)
      let made = (try? FileManager.default.createDirectory(at: own, withIntermediateDirectories: true)) != nil
      return made && (try? place(urls[index], into)) != nil ? into : nil
    }
    guard !files.isEmpty, !Task.isCancelled else {
      try? FileManager.default.removeItem(at: folder)
      return nil
    }
    return HandedOver(files: files, folder: folder, missed: urls.count - files.count)
  }

  private static let folderName = "Picked"
}
