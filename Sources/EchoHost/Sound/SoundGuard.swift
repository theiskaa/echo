import EchoWire
import Synchronization

/// What one session knows of its sound, written by whoever learns it, at once, and read by the session's one sound
/// owner, which may be waiting on a capture meanwhile. Each news wakes the owner, and what it acts on is always the
/// newest: asks it hasn't taken up yet that a newer one replaced are never answered or set up.
///
/// It also stops the sound ahead of the owner: a newer ask, the lock, the person here saying no or stopping it, the
/// grant withdrawn, the lease run out and the session's end close the line at once, and a datagram of any setup but the
/// one sending now is never sent. An ask seen through a lock, a no, a stop, a withdrawal or a lapsed lease, or made
/// while the screen was locked or the person's answer was no, is over for good: unlocking or a yes never brings it
/// back, and only a new ask is heard. An ask made before the person answered waits for their answer.
final class SoundGuard: Sendable {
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
    fileprivate(set) var overThrough: UInt32 = 0
    /// The newest ask for no sound, as the viewer stopping its press sends; 0 before the first.
    fileprivate(set) var mutedAt: UInt32 = 0
    /// The newest ask stopped as it stood, by Stop Sound or the picture beside it failing; 0 before the first.
    fileprivate(set) var stoppedAt: UInt32 = 0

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
  }

  private struct State {
    var news = News()
    // The line of the setup sending now, whose datagrams alone go.
    var line: SoundLine?
    // Lease checks since the viewer was last heard on the control lane.
    var unheard = 0
  }

  /// An element each time there is news, the newest waiting: the owner reads ``news`` on each.
  let wakes: AsyncStream<Void>
  private let wake: AsyncStream<Void>.Continuation
  private let state = Mutex(State())

  init() {
    (wakes, wake) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
  }

  /// The news as it stands now.
  var news: News {
    state.withLock { $0.news }
  }

  /// Whether a setup's datagrams go now.
  var isSending: Bool {
    state.withLock { $0.line != nil }
  }

  /// The viewer asked again: what an older ask set up stops sending.
  ///
  /// - Parameter wanted: The ask.
  func asked(_ wanted: SoundWanted) {
    tell { state in
      guard wanted.request > state.news.wanted?.request ?? 0 else {
        return
      }
      state.news.wanted = wanted
      if wanted.profile == nil {
        state.news.mutedAt = wanted.request
      }
      Self.shut(&state)
      // Asked while it may not be heard: denied, and never heard once that changes.
      if wanted.profile != nil, state.news.locked == true || state.news.withdrawn || state.news.leave == false {
        state.news.overThrough = wanted.request
      }
    }
  }

  /// The viewer is ready for a setup: kept only for the newest ask, as one for any other can never start.
  ///
  /// - Parameter ready: Its ready.
  func readied(_ ready: SoundReady) {
    tell { state in
      if ready.request == state.news.wanted?.request {
        state.news.ready = ready
      }
    }
  }

  /// The screen locked or unlocked, or another account came in front: locked, nothing is sent, and the ask served now
  /// is over for good.
  ///
  /// - Parameter locked: Whether it is locked.
  func lock(_ locked: Bool) {
    tell { state in
      state.news.locked = locked
      if locked {
        Self.end(asked: &state)
      }
    }
  }

  /// The person here answered whether the viewer may hear the Mac: a no ends the ask served or waiting now for good,
  /// and a yes lets the ask waiting for it go on.
  ///
  /// - Parameter allows: Whether it may.
  func leave(_ allows: Bool) {
    tell { state in
      state.news.leave = allows
      if !allows {
        Self.end(asked: &state)
      }
    }
  }

  /// The viewer's leave to hear the Mac was withdrawn for good: nothing is sent from now on, and every ask is denied.
  func withdraw() {
    tell { state in
      state.news.withdrawn = true
      Self.end(asked: &state)
    }
  }

  /// The newest ask is over for good, as Stop Sound or the picture beside it failing leaves it: the viewer is told it
  /// stopped, whether or not it was taken up yet.
  func expire() {
    tell { state in
      state.news.stoppedAt = max(state.news.stoppedAt, state.news.wanted?.request ?? 0)
      Self.end(asked: &state)
    }
  }

  /// Every ask up to this one is over for good, as the owner passes over asks that only carry on a press that was:
  /// a newer ask, which may have come since the owner chose to, still stands.
  ///
  /// - Parameter request: The newest ask it passes over.
  func expire(through request: UInt32) {
    tell { state in
      state.news.overThrough = max(state.news.overThrough, request)
      Self.shut(&state)
    }
  }

  /// The session is ending: nothing is sent from now on, and the owner hears of nothing after.
  func end() {
    tell { state in
      state.news.ended = true
      Self.shut(&state)
    }
    wake.finish()
  }

  /// The capture or sending of a setup failed: it stops, and the viewer is told `answer`.
  ///
  /// - Parameters:
  ///   - epoch: The setup's epoch.
  ///   - answer: What the viewer is told.
  func fail(_ epoch: UInt32, _ answer: SoundAnswer) {
    tell { state in
      state.news.failed = (epoch, answer)
      if state.line?.epoch == epoch {
        Self.shut(&state)
      }
    }
  }

  /// The viewer was heard on the control lane, which carries its words in order: a mute it sent before has arrived.
  func heard() {
    state.withLock { $0.unheard = 0 }
  }

  /// One check of an ask's lease, from its ready on: its ask ends for good, then and there, once the viewer has gone
  /// unheard for `checks` of them or this Mac's screen no longer reads as unlocked. A lease whose ask is no longer the
  /// newest, or is over, ends without touching the newer one.
  ///
  /// - Parameters:
  ///   - request: The ask the lease is for.
  ///   - checks: How many checks without a word end it.
  ///   - unlocked: Whether this Mac's screen reads as unlocked with this account in front.
  /// - Returns: Whether the lease is over, so its checks stop.
  func lapse(_ request: UInt32, after checks: Int, unlocked: Bool) -> Bool {
    let (over, ended) = state.withLock { state -> (Bool, Bool) in
      guard state.news.wanted?.request == request, request > state.news.overThrough else {
        return (true, false)
      }
      state.unheard += 1
      guard state.unheard >= checks || !unlocked else {
        return (false, false)
      }
      Self.end(asked: &state)
      return (true, true)
    }
    if ended {
      Log.sound.notice("Sound stopped: the viewer went unheard, or this Mac's screen can't be read")
      wake.yield()
    }
    return over
  }

  /// The lease of an ask starts afresh, as at its ready.
  func leaseStarts() {
    state.withLock { $0.unheard = 0 }
  }

  /// Opens the line of a setup whose capture started, unless it is no longer admitted.
  ///
  /// - Parameters:
  ///   - line: The setup's line.
  ///   - request: The ask it answers.
  /// - Returns: Whether it opened.
  func open(_ line: SoundLine, for request: UInt32) -> Bool {
    state.withLock { state in
      guard state.news.admits(request), state.news.failed?.epoch != line.epoch else {
        return false
      }
      state.line = line
      line.open()
      return true
    }
  }

  /// The owner stopped what it served: nothing of it is sent.
  func close() {
    state.withLock { Self.shut(&$0) }
  }

  /// Whether an answer for this ask may still go: any that ends it, but one that sets up or starts sound only while
  /// the ask is the newest and nothing ended it, and one that says the person is asked only while that still holds.
  ///
  /// - Parameter state: The answer.
  /// - Returns: Whether it may.
  func answers(_ state: SoundState) -> Bool {
    let news = news
    return switch state.answer {
    case .configured, .listening: news.admits(state.request)
    case .asking: news.stands(state.request) && news.leave == nil
    case .off, .denied, .unavailable, .stopped: true
    }
  }

  /// Whether a datagram of this setup may go now.
  ///
  /// - Parameter epoch: The setup's epoch.
  /// - Returns: Whether it may.
  func sends(_ epoch: UInt32) -> Bool {
    state.withLock { $0.line?.epoch == epoch }
  }

  // Changes the state, then wakes the owner.
  private func tell(_ change: (inout State) -> Void) {
    state.withLock { change(&$0) }
    wake.yield()
  }

  private static func end(asked state: inout State) {
    state.news.overThrough = max(state.news.overThrough, state.news.wanted?.request ?? 0)
    shut(&state)
  }

  private static func shut(_ state: inout State) {
    state.line?.close()
    state.line = nil
  }
}
