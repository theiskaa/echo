import Darwin

/// The Chromium apps whose accessibility tree Echo switched on so a viewer's focus can be followed into their fields:
/// each only while a watch follows it in front, switched back off the moment none does, and never one whose tree was
/// on already, so nothing Echo didn't switch on is ever switched off. Each one switched on is kept on disk until it is
/// switched back off, so a launch after Echo ended without switching it off does so, for the same app still running.
/// A class, as every session's watch shares it.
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
    /// Whether the app's tree is on, as its attribute says; nil when it won't say.
    var isOn: (_ app: pid_t, _ tree: WebTree) -> Bool?
    /// Switches the app's tree on or off; whether it took.
    var set: (_ app: pid_t, _ tree: WebTree, _ on: Bool) -> Bool
    /// The apps kept as switched on.
    var kept: () -> [Switched]
    /// Keeps the apps switched on now, replacing those kept.
    var keep: ([Switched]) -> Void
  }

  private let source: Source
  // The apps switched on, by process.
  private var switched: [pid_t: Switched] = [:]
  // The app each watch follows in front.
  private var held: [AnyHashable: pid_t] = [:]

  /// Creates the apps switched on, none yet: any kept from before, still running, are switched back off.
  ///
  /// - Parameter source: Where apps are looked at and asked.
  init(source: Source) {
    self.source = source
    let left = source.kept()
    for app in left where source.launched(app.app) == app.launched {
      _ = source.set(app.app, app.tree, false)
    }
    if !left.isEmpty {
      source.keep([])
    }
  }

  /// A watch follows `app` in front, or none: its tree is switched on, if it is a Chromium app whose tree is off, and
  /// the app it followed before is switched back off unless another watch follows it.
  ///
  /// - Parameters:
  ///   - app: The app followed; nil for none.
  ///   - watch: The watch.
  func follow(_ app: pid_t?, by watch: AnyHashable) {
    let before = held[watch]
    guard app != before else {
      return
    }
    held[watch] = app
    if let app, switched[app] == nil {
      switchOn(app)
    }
    if let before, !held.values.contains(before) {
      switchOff(before)
    }
  }

  // A tree unread counts as off, as an app's is until asked.
  private func switchOn(_ app: pid_t) {
    guard let tree = source.tree(app),
      let launched = source.launched(app),
      source.isOn(app, tree) != true,
      source.set(app, tree, true)
    else {
      return
    }
    switched[app] = Switched(app: app, launched: launched, tree: tree)
    source.keep(Array(switched.values))
  }

  private func switchOff(_ app: pid_t) {
    guard let was = switched.removeValue(forKey: app) else {
      return
    }
    _ = source.set(app, was.tree, false)
    source.keep(Array(switched.values))
  }
}
