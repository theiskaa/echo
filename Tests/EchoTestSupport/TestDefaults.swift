import Foundation
import Testing

/// A user defaults suite of a test's own: empty as it is made, and emptied and its file deleted once the test lets it
/// go. Its name comes from a small pool every test process shares, each name held by a lock while a suite has it:
/// macOS keeps a file for every domain ever named, and a name per test left so many that its preferences service ran
/// out of open files and turned apps away. The pool, not the deletion, keeps the files few: the preferences service
/// writes a domain's file when it chooses, and may write it again after it is deleted.
public final class TestDefaults {
  /// How many suites may be open at once, across every test process.
  public static let pool = 256
  /// What every name in the pool starts with.
  public static let prefix = "echo-tests-"

  /// The suite.
  public let defaults: UserDefaults
  /// The suite's name, held while the suite lives, and longer while a test keeps the hold.
  public let hold: Hold

  /// The suite's name, which its file is named for.
  public var name: String {
    hold.name
  }

  /// Takes a free name from the pool and makes its suite, empty.
  public init() throws {
    hold = try #require(try Hold.take(), "Every name in the pool is in use")
    defaults = try #require(UserDefaults(suiteName: hold.name))
    Self.clear(defaults, named: hold.name)
  }

  deinit {
    Self.clear(defaults, named: name)
    try? FileManager.default.removeItem(at: Self.file(named: name))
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

  // Each key, then the domain, then what is kept written: removing the domain alone leaves a late write on disk.
  private static func clear(_ defaults: UserDefaults, named name: String) {
    defaults.persistentDomain(forName: name)?
      .keys
      .forEach(defaults.removeObject)
    defaults.removePersistentDomain(forName: name)
    defaults.synchronize()
  }
}
