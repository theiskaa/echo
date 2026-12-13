import Foundation
import Testing

/// A user defaults suite of a test's own: empty as it is made, and removed once the test lets it go.
public final class TestDefaults {
  /// The suite.
  public let defaults: UserDefaults
  /// The suite's name, which its file is named for.
  public let name = UUID().uuidString

  /// Makes the suite.
  public init() throws {
    defaults = try #require(UserDefaults(suiteName: name))
  }

  deinit {
    defaults.removePersistentDomain(forName: name)
  }
}
