import Testing

/// Where held tasks wait until a test lets them go, all at once and for good, taking no turns while they wait: a task
/// held this way stays held however long anything else runs.
public final class Release: Sendable {
  private let opened = Told<Void>()

  /// Shut: whoever waits, waits.
  public init() {}

  /// Lets go whoever waits, and whoever comes to wait later passes at once.
  public func open() {
    opened.record(())
  }

  /// Waits until the release is open: at once when it is. A release never opened holds its task until the task is
  /// cancelled, which fails the test where it waited.
  ///
  /// - Parameter sourceLocation: Where the task waited.
  public func wait(sourceLocation: SourceLocation = #_sourceLocation) async {
    await opened.until(sourceLocation: sourceLocation) { [opened] in !opened.all.isEmpty }
  }
}
