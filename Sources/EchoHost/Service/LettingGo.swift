import EchoLink

/// When a session, and every session before it, has let go of everything it held: so a session waits for all of
/// them before it posts, even when one in between never started or none runs between them, and a key the oldest
/// still holds is never let go after a newer one pressed it. Copies share what they wait on.
struct LettingGo: Sendable {
  /// Ends once this session and every one before it have let go.
  let all = Ending()
  // Whether this session has let go, which only counts once.
  private let own = Ending()
  /// When the session seated before this one, and every one before it, had let go; nil for none, or once they all
  /// had as this one was seated.
  let before: Ending?

  /// One session's letting go.
  ///
  /// - Parameter before: The letting go of the session seated before this one, if any, whether or not it still runs.
  init(after before: LettingGo?) {
    self.before = before.flatMap { $0.all.hasEnded ? nil : $0.all }
  }

  /// This session has let go of everything it held: ``all`` ends now, or once every session before it has too,
  /// without this one waiting on them.
  func done() {
    guard own.finish() else {
      return
    }
    guard let before, !before.hasEnded else {
      all.finish()
      return
    }
    // Unstructured: the session that let go goes on with its end, as one before it may take a while yet.
    Task { [all] in
      await before.wait()
      all.finish()
    }
  }
}
