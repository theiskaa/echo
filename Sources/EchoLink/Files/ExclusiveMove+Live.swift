import Darwin
import Foundation
import System

extension ExclusiveMove {
  /// The system's exclusive rename, which never replaces what is there and follows no link, and the system's own word
  /// on where a held folder is.
  static let live = ExclusiveMove(move: renamed, place: located)

  // Unsafe: renameatx_np reads the two names only inside their closures, and the caller holds both descriptors open
  // until it returns. The result and errno are read in the same closure, with nothing run between them that could
  // change errno. RENAME_EXCL fails with EEXIST rather than replace anything, and RENAME_NOFOLLOW_ANY follows no link.
  private static func renamed(_ name: String, _ source: FileDescriptor, _ target: String, _ folder: FileDescriptor)
    -> Outcome
  {
    let flags = UInt32(RENAME_EXCL | RENAME_NOFOLLOW_ANY)
    return name.withCString { from in
      target.withCString { to in
        guard unsafe renameatx_np(source.rawValue, from, folder.rawValue, to, flags) != 0 else {
          return .moved
        }
        let code = errno
        guard code != EEXIST else {
          return .taken
        }
        Log.files.notice("A move failed: errno \(code, privacy: .public)")
        return .failed
      }
    }
  }

  // Unsafe: F_GETPATH writes at most MAXPATHLEN bytes, NUL included, into a buffer of that size that lives through the
  // call; fstat and lstat fill values of their own and read the path only during the call. The path is trusted only
  // when it names the very folder held, the same device and file number, and never a link standing in for it.
  private static func located(_ folder: FileDescriptor) -> URL? {
    var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
    let read = buffer.withUnsafeMutableBytes { bytes in
      guard let start = bytes.baseAddress else {
        return Int32(-1)
      }
      return unsafe fcntl(folder.rawValue, F_GETPATH, start)
    }
    let bytes = buffer.prefix { $0 != 0 }
      .map { UInt8(bitPattern: $0) }
    guard read != -1, let path = String(validating: bytes, as: UTF8.self) else {
      return nil
    }
    var held = stat()
    var there = stat()
    guard unsafe fstat(folder.rawValue, &held) == 0, unsafe lstat(path, &there) == 0 else {
      return nil
    }
    guard held.st_dev == there.st_dev, held.st_ino == there.st_ino else {
      return nil
    }
    return URL(filePath: path, directoryHint: .isDirectory)
  }
}
