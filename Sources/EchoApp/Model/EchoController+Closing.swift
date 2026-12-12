import EchoHost

extension EchoController {
  /// Whether no session is open here or from here, none is asked for or winding down, and Echo isn't closed: what an
  /// update waits for before it closes Echo to new sessions. Observable.
  var isIdle: Bool {
    Self.isIdle(
      closed: isClosed,
      stopsUnderway: stopsUnderway,
      host: host,
      visiting: viewer?.visit.visiting != nil,
      drainingVisits: viewer?.visit.drainingVisits ?? 0
    )
  }

  /// Whether Echo is idle enough for an update to close it.
  ///
  /// - Parameters:
  ///   - closed: Whether Echo is reopening, or already closed for an update.
  ///   - stopsUnderway: Services switched off whose sessions may still post until they end.
  ///   - host: The session this Mac shares, and the Mac asking for one.
  ///   - visiting: Whether this Mac shows another.
  ///   - drainingVisits: Visits that ended and still let go of their session.
  /// - Returns: Whether it is idle.
  static func isIdle(
    closed: Bool,
    stopsUnderway: Int,
    host: HostState,
    visiting: Bool,
    drainingVisits: Int
  ) -> Bool {
    !closed && stopsUnderway == 0 && host.viewer == nil && host.request == nil && !visiting && drainingVisits == 0
  }

  /// Closes Echo to new sessions for an update, while it is idle: no Mac may open this one, nor this one another,
  /// until ``resumeAfterUpdate()``, and sharing stops listening so the new version can.
  ///
  /// - Returns: Whether it closed, or when to ask again.
  func closeIfIdle() async -> IdleAnswer {
    let service = service
    return await Self.close(
      idle: isIdle,
      shut: { self.shutForUpdate($0) },
      sharing: { await service?.closeIfIdle() ?? .closed },
      letGo: letGoForReopen
    )
  }

  /// Closes Echo for an update: shut before sharing is asked, so nothing starts while it answers; open again when
  /// sharing isn't idle yet; and let go once it is.
  ///
  /// - Parameters:
  ///   - idle: Whether Echo is idle (``isIdle``).
  ///   - shut: Shuts Echo to sessions, or opens it again.
  ///   - sharing: Closes sharing if it is idle, or says when to ask again.
  ///   - letGo: Lets go of what this copy holds, so the new version can take it.
  /// - Returns: Whether it closed, or when to ask again.
  static func close(
    idle: Bool,
    shut: (Bool) -> Void,
    sharing: () async -> IdleAnswer,
    letGo: () async -> Void
  ) async -> IdleAnswer {
    guard idle else {
      return .retry(after: .zero)
    }
    shut(true)
    let answer = await sharing()
    guard answer == .closed else {
      shut(false)
      return answer
    }
    await letGo()
    return .closed
  }

  /// An update that closed Echo didn't install: sessions open again, and sharing comes back as the person left it.
  func resumeAfterUpdate() {
    shutForUpdate(false)
    resumeSharing()
  }

}
