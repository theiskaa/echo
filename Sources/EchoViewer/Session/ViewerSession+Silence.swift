import EchoLink

// The link's silence: judged four times a second, a standby dialled while it lasts, and the link given up past that.
extension ViewerSession {
  nonisolated func watchSilence(of link: Link, wantStandby: Newest<Void>) async throws(LinkError) {
    while (try? await clock.sleep(for: Self.silenceCheck)) != nil {
      switch await checkSilence() {
      case .wait:
        break
      case .dialStandby:
        wantStandby.say()
      case .giveUp:
        await giveUp()
        // What QUIC believed of the link given up: after five seconds of silence, a moment more costs nothing.
        await Self.logHealth(of: link)
        throw .closed
      }
    }
  }

  // Dials a standby each time the silence check asks, one at a time; true once one takes over, held in ``inHand``.
  func standbys(_ standby: Standby, wanted: AsyncStream<Void>) async -> Bool {
    for await _ in wanted where !Task.isCancelled {
      let dialled = await Result { () async throws(LinkError) in try await standby(StallRule.standbyLimit) }
      if takesOver(dialled) {
        return true
      }
    }
    return false
  }

  // A standby that connected takes over while the link is still silent, held in ``inHand``, and is let go once the
  // link answered again or the session is ending anyway.
  private func takesOver(_ dialled: Result<Link, LinkError>) -> Bool {
    switch dialled {
    case .success(let next):
      let arrived = framesArrived.load(ordering: .relaxed)
      let sending = transfers?.isSendingPaste ?? false
      switch liveness.standbyConnected(at: elapsed(), ending: Task.isCancelled, arrived: arrived, sending: sending) {
      case .letGo(let answered):
        if answered {
          Log.viewing.notice("A standby connected after the link answered again, and is let go")
        }
        next.discard()
        return false
      case .takesOver(let silentFor, let line):
        inHand = next
        let after = silentFor / .milliseconds(1)
        Log.viewing.notice("A standby took over after \(Int(after), privacy: .public) ms of silence")
        if let line {
          Log.viewing.notice("\(line, privacy: .public)")
        }
        return true
      }
    case .failure(let error):
      liveness.standbyFailed()
      Log.viewing.notice("A standby didn't connect: \(String(describing: error), privacy: .public)")
      return false
    }
  }

  // A reading of the link: logged with what the link carried when asked, and judged by the refresh rule, whose finding
  // is only logged for now.
  func read(_ health: LinkHealth?, logged: Bool) {
    if logged, let health, let tally {
      Log.viewing.notice("Link: \(health.logLine, privacy: .public); \(tally.logLine, privacy: .public)")
    }
    if refresh.read(health, at: elapsed()), let health {
      Log.viewing.notice("The link looks poisoned, a refresh would go now: \(health.logLine, privacy: .public)")
    }
  }

  private static func logHealth(of link: Link) async {
    if let health = await link.health() {
      Log.viewing.notice("Link: \(health.logLine, privacy: .public); \(link.tally.logLine, privacy: .public)")
    }
  }

  // The link stayed silent past every standby: it is given up, and closed from here.
  private func giveUp() {
    Log.viewing.notice("No reply for \(StallRule.givenUpAfter, privacy: .public); the link is given up")
    endSilence(.gaveUp)
  }

  // What the silence calls for now, as ``StallRule`` says. A silence noticed now is logged with what QUIC believes of
  // the path.
  private func checkSilence() -> StallRule.Step {
    guard let check = liveness.check(at: elapsed(), sending: transfers?.isSendingPaste ?? false) else {
      return .wait
    }
    if check.silent {
      watching?.silent = true
    } else {
      watching?.answers()
    }
    publish()
    if let line = check.line {
      Log.viewing.notice("\(line, privacy: .public)")
      healthAsks.say(true)
    }
    return check.step
  }

  // The silence open as the session ends, if one is, is logged with how it ended.
  func endSilence(_ outcome: SilenceLog.Outcome) {
    if let line = liveness.ended(at: elapsed(), arrived: framesArrived.load(ordering: .relaxed), outcome) {
      Log.viewing.notice("\(line, privacy: .public)")
    }
  }
}
