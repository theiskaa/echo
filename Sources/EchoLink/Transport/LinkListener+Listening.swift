extension LinkListener {
  /// Runs `listen` until it ends, which only its failing, `full` firing or the caller being cancelled ends, and says
  /// how it ended. Once `full` fires no new connection is taken and no new session starts, and it ends once the
  /// sessions running then are over, so a person viewing this Mac isn't cut off by a crowd of others.
  ///
  /// - Parameters:
  ///   - full: Fires once the shared Mac keeps too much of what connections left.
  ///   - sessions: The sessions `listen` runs.
  ///   - stopTaking: Stops `listen` taking new connections, while it goes on with those it took.
  ///   - listen: Listens.
  /// - Throws: ``LinkError/closed`` once cancelled, whether `listen` then returns or throws; ``LinkError/overfull``
  ///   once `full` fired and the sessions running then are over; ``LinkError/cantListen`` otherwise.
  static func listening(
    until full: Ending,
    sessions: RunningSessions,
    stopTaking: @escaping @Sendable () -> Void,
    _ listen: @escaping @Sendable () async throws -> Void
  ) async throws(LinkError) {
    do {
      try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { try await listen() }
        group.addTask {
          await full.wait()
          // Cancelled as listening ended for another reason: nothing to say.
          guard !Task.isCancelled else {
            return
          }
          Log.link.error("Stopped taking connections: it keeps too much of those it took")
          stopTaking()
          await sessions.finish()
          guard Task.isCancelled else {
            throw LinkError.overfull
          }
        }
        defer { group.cancelAll() }
        try await group.next()
      }
    } catch {
      guard !Task.isCancelled else {
        throw .closed
      }
      if case LinkError.overfull = error {
        Log.link.error("Stopped sharing, its sessions over")
        throw .overfull
      }
      Log.link.error("Can't listen: \(String(describing: error), privacy: .public)")
      throw .cantListen
    }
    guard Task.isCancelled else {
      Log.link.error("Stopped listening by itself")
      throw .cantListen
    }
    throw .closed
  }
}
