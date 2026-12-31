import EchoLink
import EchoModel

/// Drawing a visit: what it shows now, published as it changes, and its waits counted down.
extension Visit {
  /// What the visit's links have carried both ways, as IP bytes and packets, from the person opening the Mac or pairing
  /// again: its sessions' before the one now, and that one's so far. An estimate.
  var carried: DataCount {
    state.carried(with: session?.tally?.carried)
  }

  // What the visit shows now, its files drawn in. What its links carried is read only where the stats card shows it.
  var current: ViewerChromeState {
    let facts = state.chromeFacts(front.facts()) { [weak self] in
      self?.carried ?? .zero
    }
    return ViewerPresenter.files(
      ViewerPresenter.chrome(facts),
      files?.shown ?? FilesShown(),
      control: state.watched?.control ?? .allowed,
      here: facts.here
    )
  }

  // Draws the visit as it is now, with the person's choices as they are now.
  func redraw() {
    guard state.opened != nil else {
      return
    }
    defer {
      announceCard()
      askNamed()
    }
    countDown()
    connection = state.connection
    lightScreen()
    let drawn = current
    front.surface.draw(drawn)
    let next = state.shown(drawn, icon: state.macs(front.facts()).icon)
    guard next != shown else {
      return
    }
    // A switch between watching and controlling is published in one transaction, so the card, the bar and Watch ·
    // Control's selection move together, as the ring drawn for it this same turn does. A first picture that comes
    // controlled is no switch, nor is the end of a visit that was: neither has a picture to turn on both sides of it.
    let staged = shown?.onStage == true && next?.onStage == true
    let switched = staged && next?.chrome.chosen != shown?.chrome.chosen
    if switched, let switching = front.switching {
      switching { shown = next }
    } else {
      shown = next
    }
  }

  // The screen stays lit for a picture in sight: under the list of Macs or Settings it sleeps by its own idle timer,
  // as a Mac that never stops changing would otherwise keep it lit for good, behind a page that shows a small still of
  // it at most. It stays lit for files on their way to the other Mac too, whatever is over the picture, as a device
  // that locks by itself leaves the visit and stops them.
  func lightScreen() {
    let lit = state.screenAwake && !covered || files?.isSending == true
    if lit != screenAwake {
      screenAwake = lit
    }
  }

  /// The files card's words are read out once for each transfer or offer, as the person can see the card.
  func announceCard() {
    let subject = files.flatMap { CardSubject.of($0.shown) }
    guard let words = announcing.next(shown?.chrome.transfer, of: subject, seen: isKey && !covered) else {
      return
    }
    announcement = CardAnnouncement(words: words, number: (announcement?.number ?? 0) + 1)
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
      // A mark that came just as the wait was cancelled is never said of the wait that took its place.
      if let chip = wait.reconnectingAfter {
        guard (try? await clock.sleep(for: chip)) != nil, !Task.isCancelled, let self else {
          return
        }
        self.state.reconnectingLasted()
        self.redraw()
      }
      let rest = wait.patience - (wait.reconnectingAfter ?? .zero)
      guard (try? await clock.sleep(for: rest)) != nil, !Task.isCancelled, let self else {
        return
      }
      self.state.waitLasted()
      self.redraw()
    }
  }

  /// Says something the front end has for the person in the note at the picture's foot, for a few seconds, in place of
  /// any note shown before.
  ///
  /// - Parameter note: The sentence a person reads.
  package func say(_ note: String) {
    showNote(note)
    redraw()
  }

  // Shows a note for a few seconds.
  func showNote(_ note: String) {
    state.show(note: note)
    notePasses.start(for: Self.passingNote) { [weak self] in
      self?.state.notePassed()
      self?.redraw()
    }
  }
}
