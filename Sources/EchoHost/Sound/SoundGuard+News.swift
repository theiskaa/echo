import EchoWire

extension SoundGuard {
  /// What the owner reads.
  struct News: Sendable {
    /// The newest ask.
    var wanted: SoundWanted?
    /// The newest ready.
    var ready: SoundReady?
    /// Whether the screen is locked or another account is in front; nil before it was read.
    var locked: Bool?
    /// Whether the person here lets this viewer hear the Mac; nil until they answered.
    var leave: Bool?
    /// Whether this viewer's leave to hear the Mac was withdrawn for good, as its session ends.
    var withdrawn = false
    /// Whether the session is ending.
    var ended = false
    /// The setup whose capture or sending failed, and what the viewer is told of it.
    var failed: (epoch: UInt32, answer: SoundAnswer)?
    /// Every ask up to this one is over for good.
    private(set) var overThrough: UInt32 = 0
    /// The newest ask for no sound, as the viewer stopping its press sends; 0 before the first.
    private(set) var mutedAt: UInt32 = 0
    /// The newest ask stopped as it stood, by Stop Sound or the picture beside it failing; 0 before the first.
    private(set) var stoppedAt: UInt32 = 0
    /// The newest ask the viewer was told stopped; 0 before the first.
    private(set) var stopTold: UInt32 = 0

    /// Whether the viewer is owed word that its press stopped: an ask for sound was stopped as it stood, and neither
    /// an answer since told it so nor the viewer ended that press itself. Owed until then, whatever the owner takes
    /// up or waits on meanwhile.
    var owesStop: Bool {
      stoppedAt > stopTold && stoppedAt > mutedAt
    }

    /// Whether the setup for this ask may start or go on: it is the newest, and nothing ended it.
    ///
    /// - Parameter request: The ask.
    /// - Returns: Whether it may.
    func admits(_ request: UInt32) -> Bool {
      stands(request) && leave == true && locked == false
    }

    /// Whether this ask is over for good, as Stop Sound, a lock, a no or a lapsed lease leaves it.
    ///
    /// - Parameter request: The ask.
    /// - Returns: Whether it is.
    func isOver(_ request: UInt32) -> Bool {
      request <= overThrough
    }

    /// Whether this ask carries on the press of the last ask over for good: it asks for sound, and the viewer never
    /// stopped its press since, as a change of network asks again before the viewer could hear its press stopped.
    ///
    /// - Parameter wanted: The ask.
    /// - Returns: Whether it does.
    func carriesOn(_ wanted: SoundWanted) -> Bool {
      wanted.profile != nil && mutedAt < overThrough
    }

    /// Whether this ask is the newest, and nothing ended it yet, though the person here may not have answered.
    ///
    /// - Parameter request: The ask.
    /// - Returns: Whether it stands.
    func stands(_ request: UInt32) -> Bool {
      !ended && !withdrawn && wanted?.request == request && request > overThrough
    }

    /// The viewer asked for no sound.
    ///
    /// - Parameter request: The ask.
    mutating func muted(at request: UInt32) {
      mutedAt = request
    }

    /// Every ask up to this one is over for good.
    ///
    /// - Parameter request: The ask.
    mutating func over(through request: UInt32) {
      overThrough = max(overThrough, request)
    }

    /// This ask was stopped as it stood.
    ///
    /// - Parameter request: The ask.
    mutating func stopped(at request: UInt32) {
      stoppedAt = max(stoppedAt, request)
    }

    /// The viewer is told this ask stopped.
    ///
    /// - Parameter request: The ask.
    mutating func toldStopped(_ request: UInt32) {
      stopTold = max(stopTold, request)
    }
  }
}
