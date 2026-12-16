import Darwin
import Foundation

/// Removes one item at a path and never what is in it, in one step: a file or a link itself, or a folder only while it
/// is empty, so nothing put anywhere meanwhile is ever thrown away with it.
enum LoneRemoval {
  /// Removes a file, or a link itself, never a folder.
  ///
  /// - Parameter file: The file.
  /// - Returns: Whether it was removed.
  @discardableResult
  static func file(_ file: URL) -> Bool {
    // Unsafe: Swift keeps the path alive for unlink, which reads it only during the call and removes only the entry
    // named, never a folder, nor a link's target.
    unsafe unlink(file.path(percentEncoded: false)) == 0
  }

  /// Removes a folder if it is empty.
  ///
  /// - Parameter folder: The folder.
  /// - Returns: Whether it was removed.
  @discardableResult
  static func emptyFolder(_ folder: URL) -> Bool {
    // Unsafe: Swift keeps the path alive for rmdir, which reads it only during the call and removes only an empty
    // directory, never what is in one, nor a link's target.
    unsafe rmdir(folder.path(percentEncoded: false)) == 0
  }
}
