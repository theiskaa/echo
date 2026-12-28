import Foundation

extension FileRead {
  /// A file open on the disk, read from where the handle stands: bytes up to the count, none at the end, nil when
  /// reading fails. Closing closes the handle.
  ///
  /// - Parameter handle: The open file.
  public init(_ handle: FileHandle) {
    self.init(
      read: { count in
        // Each read's bytes wait in an autorelease pool, which a task drains only as it waits: a loop reading 1 GB held
        // 1,081 MB at its end, and 6 MB with a pool of its own (macOS 27, M5 Pro).
        autoreleasepool {
          do {
            return try handle.read(upToCount: count) ?? Data()
          } catch {
            return nil
          }
        }
      },
      close: { try? handle.close() }
    )
  }
}
