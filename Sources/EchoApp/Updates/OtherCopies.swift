import AppKit

/// The other copies of Echo running in this account, as the system lists running apps.
enum OtherCopies {
  /// Returns once no copy of Echo but this one runs in this account, or once cancelled: woken by the system's list of
  /// running apps as it changes, never by asking again and again.
  static func gone() async {
    let (changes, changed) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
    let watch = NSWorkspace.shared.observe(\.runningApplications, options: [.initial, .new]) { _, _ in
      changed.yield()
    }
    defer { watch.invalidate() }
    for await _ in changes where !running() {
      return
    }
  }

  /// Whether a running app is a copy of Echo other than this one: the only apps an update waits for or stops.
  ///
  /// - Parameter app: The running app.
  /// - Returns: Whether it is.
  static func has(_ app: NSRunningApplication) -> Bool {
    isOne(pid: app.processIdentifier, bundleID: app.bundleIdentifier, besides: getpid())
  }

  /// Whether a process is a copy of Echo other than `own`.
  ///
  /// - Parameters:
  ///   - pid: The process.
  ///   - bundleID: Its app's bundle ID, if it has one.
  ///   - own: This process, which is never another copy.
  /// - Returns: Whether it is.
  nonisolated static func isOne(pid: pid_t, bundleID: String?, besides own: pid_t) -> Bool {
    pid != own && bundleID == Configuration.bundleID
  }

  private static func running() -> Bool {
    NSRunningApplication.runningApplications(withBundleIdentifier: Configuration.bundleID)
      .contains { has($0) && !$0.isTerminated }
  }
}
