import Foundation

extension FileRead {
  /// A file open on the disk, read from where the handle stands: bytes up to the count, none at the end, nil when
  /// reading fails. Closing closes the handle.
  ///
  /// - Parameter handle: The open file.
  init(_ handle: FileHandle) {
    self.init(
      read: { count in
        do {
          return try handle.read(upToCount: count) ?? Data()
        } catch {
          return nil
        }
      },
      close: { try? handle.close() }
    )
  }
}
