import EchoLink
import EchoUI

/// Drawing a visit: what it shows now, published as it changes, and its waits counted down.
extension Visit {
  /// What the visit's links have carried both ways, as IP bytes and packets, from the person opening the Mac or pairing
  /// again: its sessions' before the one now, and that one's so far. An estimate.
  var carried: DataCount {
    state.carried(with: session?.tally?.carried)
  }

  // What the visit shows now, its files drawn in.
  var current: ViewerChromeState {
    let chrome = ViewerPresenter.chrome(
      state.chromeFacts(front.facts(), canDownload: front.download != nil, carried: carried)
    )
    return ViewerPresenter.files(chrome, files?.shown ?? FilesShown(), control: state.watched?.control ?? .allowed)
  }

  // Draws the visit as it is now, with the person's choices as they are now.
  func redraw() {
    guard state.opened != nil else {
      return
    }
    countDown()
    connection = state.connection
    if state.screenAwake != screenAwake {
      screenAwake = state.screenAwake
    }
    let drawn = current
    front.surface.draw(drawn)
    let next = state.shown(drawn, icon: state.macs(front.facts()).icon)
    if next != shown {
      shown = next
    }
  }

  // Counts a wait down from when it begins, so the window says Reconnecting over the picture once a reconnect has
  // lasted, and what to check once any wait has; a new wait, or none, starts again.
  private func countDown() {
    guard state.waitMovedOn() else {
      return
    }
    waitLasts?.cancel()
    guard let wait = state.waited else {
      return
    }
    // Unstructured: says a wait has lasted, at each mark once; cancelled when the wait changes or the visit ends.
    waitLasts = Task { [weak self, clock] in
      if let chip = wait.reconnectingAfter {
        guard (try? await clock.sleep(for: chip)) != nil, let self else {
          return
        }
        self.state.reconnectingShown = true
        self.redraw()
      }
      guard (try? await clock.sleep(for: wait.patience - (wait.reconnectingAfter ?? .zero))) != nil, let self else {
        return
      }
      self.state.stillWaiting = true
      self.redraw()
    }
  }

  // Shows a note for a few seconds.
  func showNote(_ note: String) {
    state.passingNote = note
    notePasses?.cancel()
    // Unstructured: the note shows for a few seconds; cancelled with the visit.
    notePasses = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: Motion.passingNote)) != nil else {
        return
      }
      self?.state.passingNote = nil
      self?.redraw()
    }
  }
}
