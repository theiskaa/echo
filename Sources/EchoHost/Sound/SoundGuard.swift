import Synchronization

/// What stops the Mac's sound the moment it must, ahead of the session's sound owner, which may be waiting on a send
/// or on the capture: a newer ask, the lock and the session's end close the line at once, and a datagram of any setup
/// but the one sending now is never sent.
final class SoundGuard: Sendable {
  private struct State {
    var newest: UInt32 = 0
    var locked: Bool?
    var ended = false
    var line: SoundLine?
    var sending: UInt32?
  }

  private let state = Mutex(State())

  /// The viewer asked again: what an older ask set up stops sending.
  ///
  /// - Parameter request: The ask's request.
  func asked(_ request: UInt32) {
    state.withLock { state in
      guard request > state.newest else {
        return
      }
      state.newest = request
      Self.shut(&state)
    }
  }

  /// The screen locked or unlocked: locked, nothing is sent.
  ///
  /// - Parameter locked: Whether it is locked.
  func lock(_ locked: Bool) {
    state.withLock { state in
      state.locked = locked
      if locked {
        Self.shut(&state)
      }
    }
  }

  /// The session is ending: nothing is sent from now on.
  func end() {
    state.withLock { state in
      state.ended = true
      Self.shut(&state)
    }
  }

  /// Whether a setup for this ask may start: not after a newer ask, the lock or the end.
  ///
  /// - Parameter request: The ask.
  /// - Returns: Whether it may.
  func admits(_ request: UInt32) -> Bool {
    state.withLock { Self.admits(request, $0) }
  }

  /// Opens the line of a setup whose capture started, unless a newer ask, the lock or the end came meanwhile.
  ///
  /// - Parameters:
  ///   - line: The setup's line.
  ///   - request: The ask it answers.
  /// - Returns: Whether it opened.
  func open(_ line: SoundLine, for request: UInt32) -> Bool {
    state.withLock { state in
      guard Self.admits(request, state) else {
        return false
      }
      state.line = line
      state.sending = line.epoch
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

  private static func admits(_ request: UInt32, _ state: State) -> Bool {
    !state.ended && state.locked == false && state.newest == request
  }

  private static func shut(_ state: inout State) {
    state.line?.close()
    state.line = nil
    state.sending = nil
  }
}
