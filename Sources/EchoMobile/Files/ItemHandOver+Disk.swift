import Foundation

extension ItemHandOver {
  /// Makes a folder, with those it is in.
  ///
  /// - Parameter folder: The folder.
  /// - Throws: Why it couldn't be made, as when the device is out of room.
  nonisolated static func make(_ folder: URL) throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  }

  /// Removes a folder of copies and all in it; one already gone is left so.
  ///
  /// - Parameter folder: The folder.
  nonisolated static func remove(_ folder: URL) {
    try? FileManager.default.removeItem(at: folder)
  }
}
