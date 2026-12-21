import EchoViewer
import EchoWire

extension Visit {
  /// Sends the password for the other Mac's lock screen, once: only while this session is in and answering, the Mac is
  /// locked and lets this device unlock it. The Mac types it there with Return only while that lock screen still
  /// stands, so it never reaches an app on a Mac unlocked meanwhile; it is kept nowhere here. The field waits until the
  /// Mac unlocks, or says it is still locked once ``unlockWaits`` passed without that; one that can't be sent says so
  /// at once.
  ///
  /// - Parameter password: What the person typed.
  func unlock(_ password: String) {
    guard let session, case .connected(let watching) = state.phase, watching.unlockable,
      !watching.lidClosed, !watching.silent, state.unlockTry != .sending
    else {
      return
    }
    guard let sent = UnlockText(password) else {
      state.unlockTry = .cantSend
      redraw()
      return
    }
    session.send(.unlock(sent))
    state.unlockTry = .sending
    redraw()
    unlockWait?.cancel()
    // Unstructured: the wait for the Mac to unlock, cancelled with the visit or by the next try; a try the lock's end
    // already closed is left as it is.
    unlockWait = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Self.unlockWaits)) != nil, !Task.isCancelled, let self,
        state.unlockTry == .sending
      else {
        return
      }
      state.unlockTry = state.watched?.locked == true ? .stillLocked : .ready
      redraw()
    }
  }
}
