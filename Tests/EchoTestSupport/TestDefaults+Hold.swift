import Darwin
import Foundation

extension TestDefaults {
  /// A name taken from the pool, held by its lock until the last that keeps it lets it go: meanwhile no other suite,
  /// in this test process or another, takes the name.
  public final class Hold: Sendable {
    /// The name.
    public let name: String
    private let lock: Int32

    private init(name: String, lock: Int32) {
      self.name = name
      self.lock = lock
    }

    deinit {
      close(lock)
    }

    /// Takes a free name, from a random slot on so a name just let go is seldom taken again at once.
    ///
    /// - Returns: The name, held; nil when every name is held.
    /// - Throws: Why a lock couldn't be opened other than its name being held, such as the process being out of open
    ///   files, which trying the other names wouldn't mend.
    static func take() throws(POSIXError) -> Hold? {
      let start = Int.random(in: 0..<pool)
      for step in 0..<pool {
        let slot = (start + step) % pool
        let path = FileManager.default.temporaryDirectory
          .appending(path: "\(prefix)\(slot).lock")
          .path(percentEncoded: false)
        let lock = open(path, O_CREAT | O_RDWR | O_EXLOCK | O_NONBLOCK | O_CLOEXEC, 0o600)
        if lock >= 0 {
          return Hold(name: prefix + String(slot), lock: lock)
        }
        let failure = errno
        guard failure == EWOULDBLOCK else {
          throw POSIXError(POSIXErrorCode(rawValue: failure) ?? .EIO)
        }
      }
      return nil
    }
  }
}
