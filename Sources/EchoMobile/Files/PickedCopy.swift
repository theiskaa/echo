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

  /// A new folder of Echo's own for picked files, in the temporary folder.
  ///
  /// - Returns: The folder; nil if it can't be made.
  static func folder() -> URL? {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: folderName, directoryHint: .isDirectory)
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    return (try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)) == nil
      ? nil : folder
  }

  // Each file into a new folder under its own name, those that fail counted as missed.
  private static func copied(_ urls: [URL], _ place: (URL, URL) throws -> Void) -> HandedOver? {
    guard let folder = folder() else {
      return nil
    }
    let files = urls.compactMap { url -> URL? in
      let into = folder.appending(path: url.lastPathComponent)
      return (try? place(url, into)) == nil ? nil : into
    }
    guard !files.isEmpty else {
      try? FileManager.default.removeItem(at: folder)
      return nil
    }
    return HandedOver(files: files, folder: folder, missed: urls.count - files.count)
  }

  private static let folderName = "Picked"
}
