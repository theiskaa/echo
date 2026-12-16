import Foundation

/// What is on the disk under a folder, for tests that bring files there: each item read as itself, never through a
/// link, and a folder that can't be read failing the test rather than reading as empty.
public enum OnDisk {
  /// Everything under a folder, files, folders and links, by its path inside it, sorted; none when it isn't there.
  ///
  /// - Parameter folder: The folder.
  /// - Returns: The paths.
  /// - Throws: The file system's error when the folder is there but can't be read.
  public static func everything(under folder: URL) throws -> [String] {
    let path = folder.path(percentEncoded: false)
    guard (try? FileManager.default.attributesOfItem(atPath: path)) != nil else {
      return []
    }
    return try FileManager.default.subpathsOfDirectory(atPath: path)
      .sorted()
  }

  /// Every file under a folder, by its path inside it, sorted; none when it isn't there.
  ///
  /// - Parameter folder: The folder.
  /// - Returns: The paths.
  /// - Throws: The file system's error when the folder, or an item in it, is there but can't be read.
  public static func files(under folder: URL) throws -> [String] {
    try everything(under: folder)
      .filter { path in
        let item = folder.appending(path: path)
          .path(percentEncoded: false)
        let attributes = try FileManager.default.attributesOfItem(atPath: item)
        return attributes[.type] as? FileAttributeType == .typeRegular
      }
  }
}
