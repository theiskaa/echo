import Darwin
import System

extension ExclusiveMove {
  /// The system's exclusive rename, which never replaces what is there and follows no link.
  static let live = ExclusiveMove { name, source, target, folder in
    // Unsafe: renameatx_np reads the two names only during the call, and the caller holds both descriptors open until
    // it returns. RENAME_EXCL fails with EEXIST rather than replace anything, and RENAME_NOFOLLOW_ANY follows no link.
    let flags = UInt32(RENAME_EXCL | RENAME_NOFOLLOW_ANY)
    guard unsafe renameatx_np(source.rawValue, name, folder.rawValue, target, flags) != 0 else {
      return .moved
    }
    return errno == EEXIST ? .taken : .failed
  }
}
