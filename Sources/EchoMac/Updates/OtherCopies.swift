import AppKit

/// The other copies of Echo running in this account, as the system lists running apps.
enum OtherCopies {
  /// The copies of Echo but this one running in this account from `bundle`: those an install opened from the app it
  /// installed, or the copy it replaces, never one installed elsewhere.
  ///
  /// - Parameter bundle: The app bundle.
  /// - Returns: The copies.
  static func running(from bundle: URL) -> [NSRunningApplication] {
    let copies = running
    var paths: [pid_t: String] = [:]
    for copy in copies {
      paths[copy.processIdentifier] = RunningCopies.executable(of: copy.processIdentifier)
    }
    let inside = RunningCopies.inside(bundle.resolvingSymlinksInPath(), besides: getpid(), among: paths)
    return copies.filter { inside.contains($0.processIdentifier) }
  }

  /// The copy a launch gives way to: the first to have started of those running in this account, wherever they were
  /// opened from.
  ///
  /// - Parameter opener: The process of the copy that opened this one in its place, if any did.
  /// - Returns: The copy; nil when this one started first.
  static func earlier(openedBy opener: pid_t?) -> EarlierCopy? {
    let copies = running
    let first = first(of: started(copies), besides: getpid(), openedBy: opener)
    guard let copy = copies.first(where: { $0.processIdentifier == first }) else {
      return nil
    }
    return EarlierCopy(
      pid: copy.processIdentifier,
      bringForward: { await bringForward(copy) },
      ended: { await ended([copy]) }
    )
  }

  /// Whether any other copy runs in this account, whenever it started, but the one that opened this one in its place.
  ///
  /// - Parameter opener: The process of that copy, if any did.
  /// - Returns: Whether one does.
  static func another(openedBy opener: pid_t?) -> Bool {
    another(in: started(running), besides: getpid(), openedBy: opener)
  }

  // When each of `copies` and this one started; one that has just ended has no time, though macOS may still list it.
  private static func started(_ copies: [NSRunningApplication]) -> [pid_t: UInt64] {
    var started: [pid_t: UInt64] = [:]
    for pid in copies.map(\.processIdentifier) + [getpid()] {
      started[pid] = RunningCopies.started(pid)
    }
    return started
  }

  /// The copy a launch gives way to, so that of copies opened together exactly one stays.
  ///
  /// - Parameters:
  ///   - started: When each running copy started, this one's among them.
  ///   - own: This process, which gives way to none when it started first.
  ///   - opener: The copy that opened this one in its place, which quits.
  /// - Returns: The first to have started; nil when that is this one.
  nonisolated static func first(of started: [pid_t: UInt64], besides own: pid_t, openedBy opener: pid_t?) -> pid_t? {
    let first = started.filter { $0.key != opener }
      .min { ($0.value, $0.key) < ($1.value, $1.key) }
    return first?.key == own ? nil : first?.key
  }

  /// Whether another copy stays beside this one.
  ///
  /// - Parameters:
  ///   - started: When each running copy started, this one's among them.
  ///   - own: This process.
  ///   - opener: The copy that opened this one in its place, which quits.
  /// - Returns: Whether one does.
  nonisolated static func another(in started: [pid_t: UInt64], besides own: pid_t, openedBy opener: pid_t?) -> Bool {
    started.keys.contains { $0 != own && $0 != opener }
  }

  /// Brings `copy` forward as opening Echo again does: macOS asks it for its window, which every version of Echo then
  /// shows. When it has just quit, macOS opens another from its place, which gives way to this one as any does.
  ///
  /// - Parameter copy: The copy.
  static func bringForward(_ copy: NSRunningApplication) async {
    let options = NSWorkspace.OpenConfiguration()
    // The copy running from there, never another in its stead, such as this one.
    options.allowsRunningApplicationSubstitution = false
    do {
      if let app = copy.bundleURL,
        try await NSWorkspace.shared.openApplication(at: app, configuration: options) == copy
      {
        return
      }
    } catch {
      Log.updates.notice("The running copy couldn't be asked: \(error.localizedDescription, privacy: .public)")
    }
    // Both copies can run from one place, and macOS then may answer with this one: the other still comes forward, with
    // the windows it has open.
    NSApplication.shared.yieldActivation(to: copy)
    copy.activate(from: .current)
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

  // Every copy of Echo but this one running in this account. The list of all apps was right each of the 106 times macOS
  // named no copy; it takes a launch 4.0 ms to read, where the copies alone take 1.4 ms, so it is read only then.
  private static var running: [NSRunningApplication] {
    let named = NSRunningApplication.runningApplications(withBundleIdentifier: Configuration.bundleID)
    let isWhole = canBeAll(named.map(\.processIdentifier), own: getpid())
    let apps = isWhole ? named : NSWorkspace.shared.runningApplications
    return apps.filter { has($0) && !$0.isTerminated }
  }

  /// Whether the copies macOS names can be all that run: this one, which runs as it asks, is among them. As a copy
  /// opens or ends, macOS at times names none at all, for 24 ms at the median and 33 ms at most, and a launch that took
  /// that for being alone stayed beside another copy.
  ///
  /// - Parameters:
  ///   - named: The process of each copy it names.
  ///   - own: This process.
  /// - Returns: Whether they can.
  nonisolated static func canBeAll(_ named: [pid_t], own: pid_t) -> Bool {
    named.contains(own)
  }

  /// Whether a running app is a copy of Echo other than this one: the only apps an update waits for or stops.
  ///
  /// - Parameter app: The running app.
  /// - Returns: Whether it is.
  static func has(_ app: NSRunningApplication) -> Bool {
    isOne(
      pid: app.processIdentifier,
      bundleID: app.bundleIdentifier,
      executable: app.executableURL,
      besides: getpid()
    )
  }

  /// Whether a process is a copy of Echo other than `own`.
  ///
  /// - Parameters:
  ///   - pid: The process.
  ///   - bundleID: Its app's bundle ID, if it has one.
  ///   - executable: The file it runs, if that is told.
  ///   - own: This process, which is never another copy.
  /// - Returns: Whether it is.
  nonisolated static func isOne(pid: pid_t, bundleID: String?, executable: URL?, besides own: pid_t) -> Bool {
    guard pid != own, bundleID == Configuration.bundleID else {
      return false
    }
    // The iPad's Echo has the same bundle ID and runs on a Mac too, from no `Contents/MacOS`, as an iPad app has none.
    let folder = executable?.deletingLastPathComponent().path
    return folder?.hasSuffix("/Contents/MacOS") ?? true
  }
}
