import CoreGraphics

extension Picture {
  /// A stream started or resized: a window that opened or closed meanwhile, or an update that failed while the stream
  /// changed, is left out, or let back, now.
  ///
  /// - Parameters:
  ///   - id: The stream.
  ///   - hiding: The windows it was asked to leave out as it started or changed.
  /// - Returns: False if that fails, as the stream is gone, and so is the picture.
  func settled(_ id: UInt64, hiding: Set<CGWindowID>) async -> Bool {
    if life.owesUpdate || hidden.numbers != hiding || !hidden.allows(life.leftOut) {
      await hiddenChanged()
      // Still the stream, and leaving out every window that must reach no viewer: else no frame of it may go.
      return life.holds(id) && hidden.allows(life.leftOut)
    }
    return true
  }

  /// Whether a filter update runs now.
  var isUpdating: Bool {
    life.updating
  }

  /// Whether a filter update is owed, as the windows to leave out changed while one ran.
  var owesUpdate: Bool {
    life.owesUpdate
  }

  /// How many times the windows to leave out changed, as the picture heard them, in whatever order they came.
  var windowChanges: Int {
    life.changesHeard
  }

  /// Whether the picture stopped, or didn't start, over a window that must reach no viewer, to run again once none is
  /// left.
  var stoppedForWindow: Bool {
    life.stoppedForWindow
  }

  /// The windows to leave out changed. One update at a time: a change while one runs is owed, and the running one
  /// applies the newest set before it stops, so an older set never lands last. A start under way checks the set
  /// itself once its stream runs, and an update for a stream that was replaced meanwhile goes no further. The update is
  /// the picture's own, never cancelled with whoever asked for it: a start of a session handed over meanwhile is
  /// cancelled with it, and its waits between looks would end at once, leaving what the stream after owes undone.
  func hiddenChanged() async {
    // Unstructured: runs to its end, a few looks at most as ``FilterTries`` says, whatever becomes of the caller,
    // which waits for it, as a start settles only once it is done.
    await Task { await updateHidden() }.value
  }

  // Updates the filter as ``hiddenChanged()`` says, in the task it began for it.
  private func updateHidden() async {
    let (restarts, updates) = change { $0.windowsChanged(noneRequired: hidden.allows([])) }
    // Stopped over a window that must reach no viewer, and none is left, as once its sheet closed: the session starts
    // the picture again, so a viewer watching gets it back without asking.
    if restarts {
      mayRestart()
    }
    var goes = updates
    while goes {
      let ranFor = life.held?.id
      guard await applyOwed() else {
        // Given up over a window that went meanwhile: the picture runs again, as no start is left to see to it.
        if change({ $0.updateEnded(applied: false, noneRequired: hidden.allows([])) }) {
          mayRestart()
        }
        goes = change { $0.takesOver(from: ranFor) }
        continue
      }
      _ = change { $0.updateEnded(applied: true, noneRequired: hidden.allows([])) }
      return
    }
  }

  // Applies the newest set for as long as one is owed: false once one couldn't be.
  private func applyOwed() async -> Bool {
    while change({ $0.takeOwed() }) {
      guard await applyHidden() else {
        return false
      }
    }
    return true
  }

  // Brings the stream's filter up to the windows hidden now, as ``FilterTries`` says how often. False when the
  // picture stopped, or the stream changed meanwhile.
  private func applyHidden() async -> Bool {
    let halts = life.halts
    var tries = FilterTries()
    while tries.goesOn {
      guard let (id, running) = life.held, halts == life.halts, !life.isChanging else {
        return false
      }
      let listing = try? await streaming.list(read())
      guard halts == life.halts, life.holds(id) else {
        return false
      }
      guard let listing else {
        tries.failed()
        continue
      }
      let allowed = hidden.allows(listing.hidden)
      if FilterTries.takes(allowed: allowed, runningAllowed: hidden.allows(life.leftOut)) {
        guard await running.stream.hide(listing) else {
          tries.failed()
          continue
        }
        if halts == life.halts {
          change { $0.tookFilter(listing.hidden, on: id) }
        }
      }
      // Said again even when the set is the same as before, as a window let back and hidden again since is left out
      // only by a filter read after.
      if allowed {
        tellLeftOut()
        return true
      }
      tries.missed()
      guard (try? await streaming.pause(FilterTries.lookEvery)) != nil else {
        return false
      }
    }
    guard halts == life.halts else {
      return false
    }
    Log.picture.error("The picture couldn't leave out one of Echo's windows that must stay out of it, so it stopped")
    await stop(telling: .pictureFailed) { $0.gaveUp(missedWindow: tries.missedWindow) }
    return false
  }
}
