import EchoLink
import Foundation

/// A folder of its own on the disk for one test, where files arrive and are kept as a Mac keeps them: in `arriving`,
/// then in Echo's kept folder, `kept`. Items named in `locked` are locked, as Finder locks a file, just before they are
/// kept, so they can't be moved; with `keptBlocked`, a file stands where the kept folder would be made, so nothing can
/// be kept.
public struct KeptOnDisk: Sendable {
  /// The test's own folder, removed by ``remove()``.
  public let root: URL
  /// Where files arrive.
  public let arriving: URL
  /// Echo's kept folder.
  public let kept: URL
  /// The names of the items that can't be moved to be kept.
  public let locked: Set<String>

  /// Makes the test's folder.
  ///
  /// - Parameters:
  ///   - locked: The names of the items that can't be moved to be kept.
  ///   - keptBlocked: Whether the kept folder can't be made.
  /// - Throws: When the folder can't be made.
  public init(locking locked: Set<String> = [], keptBlocked: Bool = false) throws {
    root = FileManager.default.temporaryDirectory
      .appending(path: UUID().uuidString, directoryHint: .isDirectory)
    arriving = root.appending(path: "Arriving", directoryHint: .isDirectory)
    kept = root.appending(path: "Kept", directoryHint: .isDirectory)
    self.locked = locked
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    if keptBlocked {
      try Data()
        .write(to: kept)
    }
  }

  /// Keeps items as a Mac does, once those named in `locked` are locked.
  ///
  /// - Parameter items: The items, where they arrived.
  /// - Returns: Those moved and those left.
  public func keep(_ items: [URL]) -> KeptItems {
    for item in items where locked.contains(item.lastPathComponent) {
      try? FileManager.default.setAttributes([.immutable: true], ofItemAtPath: item.path(percentEncoded: false))
    }
    return KeptFolder.keep(items, in: kept, now: Date(timeIntervalSince1970: 1_000_000))
  }

  /// What a file holds, read from the disk.
  ///
  /// - Parameter item: The file.
  /// - Returns: Its bytes.
  /// - Throws: The file system's error when nothing there can be read.
  public func bytes(at item: URL) throws -> Data {
    try Data(contentsOf: item)
  }

  /// Whether the folder where files arrive is gone.
  public var arrivingGone: Bool {
    !FileManager.default.fileExists(atPath: arriving.path(percentEncoded: false))
  }

  /// The names of the files in the kept folder, whichever transfer's folder holds them, sorted.
  ///
  /// - Returns: The names.
  /// - Throws: The file system's error when the kept folder is there but can't be read.
  public func keptNames() throws -> [String] {
    try OnDisk.files(under: kept)
      .map { URL(filePath: $0).lastPathComponent }
      .sorted()
  }

  /// Unlocks what was locked and removes the test's folder.
  public func remove() {
    let items = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
    while let item = items?.nextObject() as? URL {
      try? FileManager.default.setAttributes([.immutable: false], ofItemAtPath: item.path(percentEncoded: false))
    }
    try? FileManager.default.removeItem(at: root)
  }
}
