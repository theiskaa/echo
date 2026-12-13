import Darwin
import Foundation
import Testing

/// A user defaults suite of a test's own: empty as it is made, and emptied and its file deleted once the test lets it
/// go. Its name comes from a small pool every test process shares, each name held by a lock while a suite has it:
/// macOS keeps a file for every domain ever named, and a name per test left so many that its preferences service ran
/// out of open files and turned apps away.
public final class TestDefaults {
  /// How many suites may be open at once, across every test process.
  public static let pool = 256
  /// What every name in the pool starts with.
  public static let prefix = "echo-tests-"

  /// The suite.
  public let defaults: UserDefaults
  /// The suite's name, which its file is named for.
  public let name: String
  // Held while this suite has the name.
  private let lock: Int32

  /// Takes a free name from the pool and makes its suite, empty.
  public init() throws {
    let (slot, lock) = try #require(Self.take(), "Every name in the pool is in use")
    name = Self.prefix + String(slot)
    self.lock = lock
    defaults = try #require(UserDefaults(suiteName: name))
    Self.clear(defaults, named: name)
  }

  deinit {
    Self.clear(defaults, named: name)
    try? FileManager.default.removeItem(at: Self.file(named: name))
    close(lock)
  }

  /// Whether `name` is one of the pool's.
  ///
  /// - Parameter name: A suite's name.
  /// - Returns: Whether it is.
  public static func isPooled(_ name: String) -> Bool {
    guard name.hasPrefix(prefix), let slot = Int(name.dropFirst(prefix.count)) else {
      return false
    }
    return slot >= 0 && slot < pool
  }

  /// The file macOS keeps the suite named `name` in.
  ///
  /// - Parameter name: The suite's name.
  /// - Returns: Its file.
  public static func file(named name: String) -> URL {
    URL.libraryDirectory
      .appending(path: "Preferences", directoryHint: .isDirectory)
      .appending(path: name)
      .appendingPathExtension("plist")
  }

  // A free slot, from a random one on so a name just let go is seldom taken again at once, and the lock that holds
  // it; nil when every slot is held.
  private static func take() -> (Int, Int32)? {
    let start = Int.random(in: 0..<pool)
    for step in 0..<pool {
      let slot = (start + step) % pool
      let path = FileManager.default.temporaryDirectory
        .appending(path: "\(prefix)\(slot).lock")
        .path(percentEncoded: false)
      let lock = open(path, O_CREAT | O_RDWR | O_EXLOCK | O_NONBLOCK | O_CLOEXEC, 0o600)
      if lock >= 0 {
        return (slot, lock)
      }
    }
    return nil
  }

  // Each key, then the domain, then what is kept written: removing the domain alone leaves a late write on disk.
  private static func clear(_ defaults: UserDefaults, named name: String) {
    defaults.persistentDomain(forName: name)?
      .keys
      .forEach(defaults.removeObject)
    defaults.removePersistentDomain(forName: name)
    defaults.synchronize()
  }
}
