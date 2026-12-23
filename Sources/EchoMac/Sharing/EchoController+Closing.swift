import EchoHost

extension EchoController {
  /// Whether no session is open here or from here, none is asked for or winding down, and Echo isn't closed: what an
  /// update waits for before it closes Echo to new sessions. Observable.
  var isIdle: Bool {
    Self.isIdle(
      closed: isClosed,
      stopsUnderway: stopsUnderway,
      host: host,
      visiting: viewer.map { $0.visit.visiting != nil || $0.visit.pairingAgain > 0 } ?? false,
      drainingVisits: viewer?.visit.drainingVisits ?? 0
    )
  }

  /// Whether Echo is idle enough for an update to close it.
  ///
  /// - Parameters:
  ///   - closed: Whether Echo is reopening, or already closed for an update.
  ///   - stopsUnderway: Services switched off whose sessions may still post until they end.
  ///   - host: The session this Mac shares, and the Mac asking for one.
  ///   - visiting: Whether this Mac shows another, or is about to, as Pair Again… opens it anew.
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
    // A Stop still holds even with no sharing left to hold it, as after sharing failed: a new version would let its
    // Mac straight back in.
    if let left = stopLeft {
      return .retry(after: left)
    }
    let service = service
    let answer = await Self.close(
      idle: isIdle,
      shut: { self.shutForUpdate(true) },
      sharing: { await service?.closeIfIdle() ?? .closed },
      letGo: letGoForReopen,
      reopen: resumeAfterUpdate
    )
    if answer == .closed {
      sharedAsClosed = service != nil
    }
    return answer
  }

  /// How long the last Stop the person made still turns its Mac away, if it does.
  var stopLeft: Duration? {
    guard let stopEnds else { return nil }
    let left = stopEnds - elapsed()
    return left > .zero ? left : nil
  }

  /// An install commits: the person's sharing switch holds as it is until Echo quits or opens again, and what it stands
  /// at is handed to the new copy (``HandoffSharing``).
  ///
  /// - Returns: The person's choice, and whether this copy shared by it as it closed.
  func handOver() -> HandoffSharing {
    handingOver = true
    let chosen = preferences.shareThisMac
    return HandoffSharing(chosen: chosen, serving: chosen && sharedAsClosed)
  }

  /// Closes Echo for an update: shut before sharing is asked, so nothing starts while it answers; open again when
  /// sharing isn't idle yet, with sharing as the person left it, which they may have switched off and on meanwhile;
  /// and let go once it is.
  ///
  /// - Parameters:
  ///   - idle: Whether Echo is idle (``isIdle``).
  ///   - shut: Shuts Echo to sessions.
  ///   - sharing: Closes sharing if it is idle, or says when to ask again.
  ///   - letGo: Lets go of what this copy holds, so the new version can take it.
  ///   - reopen: Opens Echo to sessions again, with sharing as the person left it (``resumeAfterUpdate()``).
  /// - Returns: Whether it closed, or when to ask again.
  static func close(
    idle: Bool,
    shut: () -> Void,
    sharing: () async -> IdleAnswer,
    letGo: () async -> Void,
    reopen: () -> Void
  ) async -> IdleAnswer {
    guard idle else {
      return .retry(after: .zero)
    }
    shut()
    let answer = await sharing()
    guard answer == .closed else {
      reopen()
      return answer
    }
    await letGo()
    return .closed
  }

  /// This copy, opened by an update, takes over once the copy it replaces has gone: its switch, its Macs and its visits
  /// open, with the person's sharing and lists read again as that copy left them.
  func takeOver() {
    preferences.readAgain()
    handingOver = false
    shutForUpdate(false)
    if preferences.shareThisMac {
      tell {
        // Before any Mac is let in, as the copy before may have been given another name for this one.
        await $0.rename(self.name)
        await $0.hold(false)
      }
    } else {
      stopSharing()
    }
    resumeSharing()
  }

  /// An update that closed Echo didn't install: sessions open again, sharing comes back as the person left it, and the
  /// lists are read again, as the new copy that went may have changed them.
  func resumeAfterUpdate() {
    preferences.shared.readListsAgain()
    handingOver = false
    shutForUpdate(false)
    resumeSharing()
  }

}
