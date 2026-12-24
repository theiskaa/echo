/// Whether a session's link still answers, from the Mac letting this one in: when the last clock reply came, the
/// silence since, and what that calls for, as ``StallRule`` says, with its lines for the log, as ``SilenceLog`` says.
/// A standby in hand is never overtaken by giving the link up, and a link given up is never taken over.
struct Liveness {
  /// What a check of the silence found.
  struct Check: Equatable {
    /// What to do.
    let step: StallRule.Step
    /// Whether the silence pauses the picture.
    let silent: Bool
    /// A line for the log, the first time a silence is noticed.
    let line: String?
  }

  /// What becomes of a standby that connected.
  enum Standby: Equatable {
    /// It takes over, after this long without a reply, with the log's line for the silence it ends.
    case takesOver(silentFor: Duration, line: String?)
    /// It is let go: the link answered again, or the session is given up or ending anyway.
    case letGo(answered: Bool)
  }

  // When the Mac let this one in, and when its last clock reply came, on the session's clock.
  private var admittedAt: Duration?
  private var lastReply = Duration.zero
  private var silences = SilenceLog()
  private var stall = StallRule()

  /// Whether the link stayed silent past every standby and was given up.
  private(set) var givenUp = false
  /// Whether a standby took over from the link.
  private(set) var handedOver = false

  /// How long the link answered once in, nil before the Mac let this one in: a session that only went silent lasted
  /// nothing.
  var inFor: Duration? {
    admittedAt.map { lastReply - $0 }
  }

  /// The Mac let this one in: silence counts from here, not from pairing, which may take the person a while.
  ///
  /// - Parameter now: When, on the session's clock.
  mutating func admitted(at now: Duration) {
    admittedAt = now
    lastReply = now
  }

  /// Whether the silence until `now` pauses the picture.
  func pauses(at now: Duration) -> Bool {
    StallRule.pauses(silentFor: now - lastReply)
  }

  /// A clock reply came.
  ///
  /// - Parameters:
  ///   - now: When.
  ///   - arrived: Frames arrived in the session so far.
  /// - Returns: The log's line for the silence it ends, if that was one.
  mutating func replied(at now: Duration, arrived: Int) -> String? {
    defer { lastReply = now }
    return silences.replied(after: lastReply, at: now, arrived: arrived)
  }

  /// What the silence calls for now.
  ///
  /// - Parameters:
  ///   - now: When.
  ///   - sending: Whether a paste's bytes from here are on their way; false unless said.
  /// - Returns: What was found, or nil with a standby in hand, which giving the link up never overtakes.
  mutating func check(at now: Duration, sending: Bool = false) -> Check? {
    guard !handedOver else {
      return nil
    }
    let quiet = now - lastReply
    let line = silences.checked(lastReply: lastReply, at: now)
    let step = stall.check(silentFor: quiet, at: now, sending: sending)
    if step == .giveUp {
      // In this same step, so a standby connecting meanwhile can't take over a link already given up.
      givenUp = true
    }
    return Check(step: step, silent: pauses(at: now), line: line)
  }

  /// A standby connected: it takes over while the link is still silent, and is let go once the link answered again,
  /// was given up, or the session is ending anyway, or while a paste's bytes from here are on their way, which handing
  /// over would cut for good.
  ///
  /// - Parameters:
  ///   - now: When.
  ///   - ending: Whether the session is ending.
  ///   - arrived: Frames arrived in the session so far.
  ///   - sending: Whether a paste's bytes from here are on their way; false unless said.
  /// - Returns: What becomes of it.
  mutating func standbyConnected(at now: Duration, ending: Bool, arrived: Int, sending: Bool = false) -> Standby {
    let silentFor = now - lastReply
    let silent = stall.connected(silentFor: silentFor)
    guard silent, !sending, !givenUp, !ending else {
      return .letGo(answered: !silent)
    }
    handedOver = true
    return .takesOver(silentFor: silentFor, line: ended(at: now, arrived: arrived, .handedOver))
  }

  /// A standby didn't connect; the next may be dialled once a second has passed since it was.
  mutating func standbyFailed() {
    stall.failed()
  }

  /// The silence open as the session ends, if one is.
  ///
  /// - Parameters:
  ///   - now: When.
  ///   - arrived: Frames arrived in the session so far.
  ///   - outcome: How it ended.
  /// - Returns: The log's line for it, once only.
  mutating func ended(at now: Duration, arrived: Int, _ outcome: SilenceLog.Outcome) -> String? {
    silences.ended(since: lastReply, at: now, arrived: arrived, outcome)
  }
}
