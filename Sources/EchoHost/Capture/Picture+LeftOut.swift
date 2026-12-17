import CoreGraphics
import EchoLink

extension Picture {
  /// A stream started or resized: a window that opened or closed meanwhile, or an update that failed while the stream
  /// changed, is left out, or let back, now. An update already running for this stream applies what is owed before
  /// it ends, so it is waited for; one still running for the stream before decides nothing here. Waits no more once
  /// the caller is cancelled, or the picture finishes.
  ///
  /// - Parameters:
  ///   - id: The stream.
  ///   - hiding: The windows it was asked to leave out as it started or changed.
  /// - Returns: False if that fails, as the stream is gone, and so is the picture.
  func settled(_ id: UInt64, hiding: Set<CGWindowID>) async -> Bool {
    settling.insert(id)
    defer { settling.remove(id) }
    if life.owesUpdate || hidden.numbers != hiding || !hidden.allows(life.leftOut) {
      hiddenChanged()
      if let update = filterUpdate, update.stream == id {
        await update.done.wait()
      }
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

  /// Whether the picture stopped, or didn't start, over a window that must reach no viewer, to run again once none of
  /// those it stopped over is left.
  var stoppedForWindow: Bool {
    life.stoppedForWindow
  }

  /// Whether none of the windows the picture stopped over must still reach no viewer.
  var missedGone: Bool {
    missed.isDisjoint(with: hidden.required)
  }

  /// The windows to leave out changed. One update at a time: a change while one runs is owed, and the running one
  /// applies the newest set before it stops, so an older set never lands last. A start under way checks the set
  /// itself once its stream runs, and an update for a stream that was replaced meanwhile goes no further. The update is
  /// claimed here, at once, and runs in a task of the picture's own, never cancelled with whoever asked for it: a
  /// start of a session handed over meanwhile is cancelled with it, and its waits between looks would end at once,
  /// leaving what the stream after owes undone. ``finish()`` ends it.
  func hiddenChanged() {
    let (restarts, updates) = change { $0.windowsChanged(missedGone: missedGone) }
    // Stopped over a window that must reach no viewer, and none is left, as once its sheet closed: the session starts
    // the picture again, so a viewer watching gets it back without asking.
    if restarts {
      mayRestart()
    }
    guard updates else {
      return
    }
    let done = Ending()
    // Unstructured: the picture's own, running a few looks at most, as ``FilterTries`` says, and cancelled as the
    // picture finishes.
    let task = Task { await updateHidden(until: done) }
    filterUpdate = (life.held?.id, task, done)
  }

  // Updates the filter as ``hiddenChanged()`` claimed, then ends `done`.
  private func updateHidden(until done: Ending) async {
    var goes = true
    while goes {
      let ranFor = life.held?.id
      if filterUpdate?.done === done {
        filterUpdate?.stream = ranFor
      }
      guard await applyOwed(on: ranFor) else {
        // Retired over a filter left unanswered: the update ended there, owing nothing to the stream after.
        if let retired, retired.stream == ranFor {
          goes = false
          continue
        }
        // Given up over a window that went meanwhile: the picture runs again, as no start is left to see to it.
        if change({ $0.updateEnded(applied: false, for: ranFor, missedGone: missedGone) }) {
          mayRestart()
        }
        goes = change { $0.takesOver(from: ranFor) }
        continue
      }
      _ = change { $0.updateEnded(applied: true, for: ranFor, missedGone: missedGone) }
      goes = false
    }
    if filterUpdate?.done === done {
      filterUpdate = nil
    }
    done.finish()
  }

  // Applies the newest set to the stream for as long as one is owed: false once one couldn't be.
  private func applyOwed(on stream: UInt64?) async -> Bool {
    while change({ $0.takeOwed() }) {
      guard await applyHidden(on: stream) else {
        return false
      }
    }
    return true
  }

  // Brings the stream's filter up to the windows hidden now, as ``FilterTries`` says how often. False when the
  // picture stopped, the stream changed meanwhile, or it is no longer the one the update runs for.
  private func applyHidden(on stream: UInt64?) async -> Bool {
    let halts = life.halts
    var tries = FilterTries()
    // The windows that must reach no viewer the last listing missed, which kept its filter from being set.
    var blocking: Set<UInt32>?
    while tries.goesOn {
      guard let (id, running) = life.held, id == stream, halts == life.halts, !life.isChanging else {
        return false
      }
      let listed = await listed(read())
      guard halts == life.halts, life.holds(id) else {
        return false
      }
      guard case .success(let listing)? = listed else {
        tries.failed()
        continue
      }
      let allowed = hidden.allows(listing.hidden)
      let runningAllowed = hidden.allows(life.leftOut)
      let keepsLeftOut = hidden.keeps(listing.hidden, from: life.leftOut)
      if FilterTries.takes(allowed: allowed, runningAllowed: runningAllowed, keepsLeftOut: keepsLeftOut) {
        let took = await answered { await running.stream.hide(listing) }
        guard let took else {
          await retire(id, under: halts)
          return false
        }
        filtersUnanswered = 0
        // A stream replaced while it took the filter says nothing for the one that replaced it.
        guard halts == life.halts, life.holds(id) else {
          return false
        }
        guard took else {
          tries.failed()
          continue
        }
        change { $0.tookFilter(listing.hidden, on: id) }
      }
      // Said again even when the set is the same as before, as a window let back and hidden again since is left out
      // only by a filter read after.
      if allowed {
        tellLeftOut()
        return true
      }
      blocking = hidden.required.subtracting(listing.hidden)
      tries.missed()
      guard (try? await streaming.pause(FilterTries.lookEvery)) != nil else {
        return false
      }
    }
    guard halts == life.halts else {
      return false
    }
    // Asked once more as it gives up over a window never found: one that went during the last look may leave the
    // stream's filter all it must be, which then stays, and any change since is applied next.
    if tries.missedWindow, hidden.allows(life.leftOut) {
      tellLeftOut()
      return true
    }
    Log.picture.error("The picture couldn't leave out one of Echo's windows that must stay out of it, so it stopped")
    missed = blocking ?? hidden.required.subtracting(life.leftOut)
    await stop(telling: .pictureFailed) { $0.gaveUp(missedWindow: tries.missedWindow) }
    return false
  }

  // A filter the stream didn't answer in time runs on, and may land after any newer one, so what the stream leaves
  // out is no longer known: the stream stops, as nothing of it may go, and the picture runs again on a new one, whose
  // filter is made from a listing read as it starts. Never a retry on top of it. After ``unansweredFilters`` in a row,
  // the picture stops instead, and the viewer is told, rather than start again and again.
  //
  // One rule wherever the filter was set: the update that ran for the stream ends with it, owing nothing to the
  // stream after, which starts from a listing of its own. A start or resize waiting on the stream to settle starts
  // again itself, or fails and says so; else the session is asked to start the picture again, or told it stopped.
  private func retire(_ id: UInt64, under halts: UInt32) async {
    guard halts == life.halts, life.holds(id) else {
      return
    }
    filtersUnanswered += 1
    let stops = filtersUnanswered >= Self.unansweredFilters
    let waited = settling.contains(id)
    retired = (id, stops)
    guard !stops else {
      filtersUnanswered = 0
      Log.picture.error("Capture filters went unanswered \(Self.unansweredFilters) times in a row; the picture stops")
      if waited {
        await letGo(change { $0.retire() })
      } else {
        await stop(telling: .pictureFailed) { $0.retire() }
      }
      return
    }
    Log.picture.error("A capture filter went unanswered for \(Self.answerLasts); the picture starts again")
    let stopped = change { $0.retire() }
    if !waited {
      mayRestart()
    }
    await letGo(stopped)
  }
}
