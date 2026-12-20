import Darwin

/// The Chromium apps whose accessibility tree Echo switched on so a viewer's focus can be followed into their fields:
/// each only while a watch follows it in front, switched back off the moment none does, and only one whose tree read
/// as off for certain, so nothing Echo didn't switch on is switched off. Each is kept on disk before it is switched on
/// and until it is switched back off, which is tried again, at each change and at a later launch, for as long as it
/// didn't take and the same app runs; an app gone, or another given its number, is forgotten. A class, as every
/// session's watch shares it.
@MainActor
final class WebTrees {
  /// An app whose tree Echo switched on.
  struct Switched: Codable, Equatable {
    /// The app's process.
    let app: pid_t
    /// When the app was launched, in seconds since 2001, which tells it apart from a later app given the same number.
    let launched: Double
    /// How its tree was asked for.
    let tree: WebTree
  }

  /// Where apps are looked at and asked: a seam, live through `NSWorkspace` and Accessibility, faked in tests.
  @MainActor
  struct Source {
    /// How the app is asked for its tree; nil for an app that isn't asked, as one that isn't Chromium's.
    var tree: (_ app: pid_t) -> WebTree?
    /// When the app was launched, as ``Switched/launched`` keeps it; nil when it isn't running or won't say.
    var launched: (_ app: pid_t) -> Double?
    /// Whether the app's tree is on, as its attributes say; nil when they don't say for certain.
    var isOn: (_ app: pid_t, _ tree: WebTree) -> Bool?
    /// Switches the app's tree on or off; whether it took.
    var set: (_ app: pid_t, _ tree: WebTree, _ on: Bool) -> Bool
    /// The apps a copy of Echo no longer running kept as switched on.
    var left: () -> [Switched]
    /// Forgets the apps those copies kept, once this copy keeps any still to switch off.
    var forgetLeft: () -> Void
    /// Keeps the apps this copy switched on, replacing those it kept; whether they were kept.
    var keep: ([Switched]) -> Bool
  }

  private let source: Source
  // The apps switched on, by process: those a watch follows, and those whose switching off is still to take.
  private var switched: [pid_t: Switched] = [:]
  // The app each watch follows in front.
  private var held: [AnyHashable: pid_t] = [:]

  /// Creates the apps switched on, none yet: any a copy of Echo no longer running left switched on are switched back
  /// off, and kept until that takes.
  ///
  /// - Parameter source: Where apps are looked at and asked.
  init(source: Source) {
    self.source = source
    for app in source.left() {
      switched[app.app] = app
    }
    guard !switched.isEmpty else {
      return
    }
    switchOffUnheld()
    if source.keep(Array(switched.values)) {
      source.forgetLeft()
    }
  }

  /// A watch follows `app` in front, or none: its tree is switched on, if it is a Chromium app whose tree is off, and
  /// the app it followed before is switched back off unless another watch follows it.
  ///
  /// - Parameters:
  ///   - app: The app followed; nil for none.
  ///   - watch: The watch.
  func follow(_ app: pid_t?, by watch: AnyHashable) {
    guard app != held[watch] else {
      return
    }
    held[watch] = app
    if let app, switched[app] == nil {
      switchOn(app)
    }
    switchOffUnheld()
    _ = source.keep(Array(switched.values))
  }

  /// Every app switched on is switched back off, as Echo quits.
  func letGo() {
    held = [:]
    switchOffUnheld()
    _ = source.keep(Array(switched.values))
  }

  // Kept before it is switched on, so Echo ending at once still leaves it to switch off.
  private func switchOn(_ app: pid_t) {
    guard let tree = source.tree(app),
      let launched = source.launched(app),
      source.isOn(app, tree) == false
    else {
      return
    }
    let entry = Switched(app: app, launched: launched, tree: tree)
    guard source.keep(Array(switched.values) + [entry]), source.set(app, tree, true) else {
      return
    }
    switched[app] = entry
  }

  // Each app no watch follows is switched off, and forgotten once that took or it no longer runs.
  private func switchOffUnheld() {
    let following = Set(held.values)
    for (app, entry) in switched where !following.contains(app) {
      if source.launched(app) != entry.launched || source.set(app, entry.tree, false) {
        switched[app] = nil
      }
    }
  }
}
