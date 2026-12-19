/// The sessions a listener runs, so that once it stops taking connections it can let those running finish, and start
/// none more, before it stops. None starts once `full` has fired, whether or not it was closed yet, so a session can't
/// slip in between the fill and the listener stopping.
actor RunningSessions {
  private var running = 0
  private var closed = false
  private let over = Ending()
  private let full: Ending

  /// None running yet.
  ///
  /// - Parameter full: Fires once the shared Mac keeps too much; none starts from then on.
  init(full: Ending) {
    self.full = full
  }

  /// Counts a session in, unless the listener is stopping.
  ///
  /// - Returns: Whether the session may run.
  func start() -> Bool {
    guard !closed, !full.hasEnded else {
      return false
    }
    running += 1
    return true
  }

  /// A session counted in by ``start()`` is over.
  func end() {
    running -= 1
    if closed, running == 0 {
      over.finish()
    }
  }

  /// Starts no session more, and returns once those running are over, or this task is cancelled.
  func finish() async {
    closed = true
    if running == 0 {
      over.finish()
    }
    await over.wait()
  }
}
