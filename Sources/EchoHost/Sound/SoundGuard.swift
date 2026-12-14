import EchoWire
import Synchronization

/// What one session knows of its sound, written by whoever learns it, at once, and read by the session's one sound
/// owner, which may be waiting on a capture meanwhile. Each news wakes the owner, and what it acts on is always the
/// newest: asks it hasn't taken up yet that a newer one replaced are never answered or set up.
///
/// It also stops the sound ahead of the owner: a newer ask, the lock, the grant withdrawn, the lease run out and the
/// session's end close the line at once, and a datagram of any setup but the one sending now is never sent. An ask
/// seen through a lock, a withdrawal or a lapsed lease is over for good: unlocking never brings it back, and only a
/// new ask is heard.
final class SoundGuard: Sendable {
  /// What the owner reads.
  struct News: Sendable {
    /// The newest ask.
    var wanted: SoundWanted?
    /// The newest ready.
    var ready: SoundReady?
    /// Whether the screen is locked or another account is in front; nil before it was read.
    var locked: Bool?
    /// Whether the person here withdrew this viewer's leave to hear the Mac.
    var withdrawn = false
    /// Whether the session is ending.
    var ended = false
    /// The setup whose capture or sending failed, and what the viewer is told of it.
    var failed: (epoch: UInt32, answer: SoundAnswer)?
    // Every ask up to this one is over for good.
    fileprivate var overThrough: UInt32 = 0

    /// Whether the setup for this ask may start or go on: it is the newest, and nothing ended it.
    ///
    /// - Parameter request: The ask.
    /// - Returns: Whether it may.
    func admits(_ request: UInt32) -> Bool {
      !ended && !withdrawn && locked == false && wanted?.request == request && request > overThrough
    }
  }

  private struct State {
    var news = News()
    var line: SoundLine?
    var sending: UInt32?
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
    state.withLock { $0.sending != nil }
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
      Self.shut(&state)
    }
  }

  /// The viewer is ready for a setup.
  ///
  /// - Parameter ready: Its ready.
  func readied(_ ready: SoundReady) {
    tell { $0.news.ready = ready }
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

  /// The person here withdrew the viewer's leave to hear the Mac: nothing is sent from now on, and every ask is denied.
  func withdraw() {
    tell { state in
      state.news.withdrawn = true
      Self.end(asked: &state)
    }
  }

  /// The ask served now is over for good, as when the viewer went unheard too long or this Mac's screen can't be read.
  func expire() {
    tell { Self.end(asked: &$0) }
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
      if state.sending == epoch {
        Self.shut(&state)
      }
    }
  }

  /// The viewer was heard on the control lane, which carries its words in order: a mute it sent before has arrived.
  func heard() {
    state.withLock { $0.unheard = 0 }
  }

  /// One check of the lease while a setup sends: whether the viewer has gone unheard for `checks` of them.
  ///
  /// - Parameter checks: How many checks without a word end the lease.
  /// - Returns: Whether it ran out.
  func lapsed(after checks: Int) -> Bool {
    state.withLock { state in
      state.unheard += 1
      return state.unheard >= checks
    }
  }

  /// Opens the line of a setup whose capture started, unless it is no longer admitted.
  ///
  /// - Parameters:
  ///   - line: The setup's line.
  ///   - request: The ask it answers.
  /// - Returns: Whether it opened.
  func open(_ line: SoundLine, for request: UInt32) -> Bool {
    state.withLock { state in
      guard state.news.admits(request) else {
        return false
      }
      state.line = line
      state.sending = line.epoch
      state.unheard = 0
      line.open()
      return true
    }
  }

  /// The owner stopped what it served: nothing of it is sent.
  func close() {
    state.withLock { Self.shut(&$0) }
  }

  /// Whether a datagram of this setup may go now.
  ///
  /// - Parameter epoch: The setup's epoch.
  /// - Returns: Whether it may.
  func sends(_ epoch: UInt32) -> Bool {
    state.withLock { $0.sending == epoch }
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
    state.sending = nil
  }
}
