import Darwin
import Foundation

/// Removes a folder only while it is empty, in one step, so nothing put in it meanwhile is ever thrown away with it.
enum EmptyFolder {
  /// Removes the folder if it is empty.
  ///
  /// - Parameter folder: The folder.
  /// - Returns: Whether it was removed.
  @discardableResult
  static func remove(_ folder: URL) -> Bool {
    // Unsafe: Swift keeps the path alive for rmdir, which reads it only during the call and removes only an empty
    // directory, never what is in one, nor a link's target.
    unsafe rmdir(folder.path(percentEncoded: false)) == 0
  }
}
