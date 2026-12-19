import AppKit

/// The other copies of Echo running in this account, as the system lists running apps.
enum OtherCopies {
  /// The copies of Echo but this one running in this account from `bundle`: those an install opened from the app it
  /// installed, or the copy it replaces, never one installed elsewhere.
  ///
  /// - Parameter bundle: The app bundle.
  /// - Returns: The copies.
  static func running(from bundle: URL) -> [NSRunningApplication] {
    let copies = NSRunningApplication.runningApplications(withBundleIdentifier: Configuration.bundleID)
      .filter { has($0) && !$0.isTerminated }
    var paths: [pid_t: String] = [:]
    for copy in copies {
      paths[copy.processIdentifier] = RunningCopies.executable(of: copy.processIdentifier)
    }
    let inside = RunningCopies.inside(bundle.resolvingSymlinksInPath(), besides: getpid(), among: paths)
    return copies.filter { inside.contains($0.processIdentifier) }
  }

  /// Returns once each of `copies` has ended, or once cancelled: woken as each ends, never by asking again and again.
  ///
  /// - Parameter copies: The copies.
  static func ended(_ copies: [NSRunningApplication]) async {
    for copy in copies {
      let (ends, ended) = AsyncStream<Void>.makeStream()
      let watch = copy.observe(\.isTerminated, options: [.initial, .new]) { copy, _ in
        if copy.isTerminated {
          ended.finish()
        }
      }
      for await _ in ends {}
      watch.invalidate()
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
}
