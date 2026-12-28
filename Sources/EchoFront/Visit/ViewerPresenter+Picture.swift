import EchoModel
import EchoViewer
import EchoWire

/// What a visit shows once the Mac let this device in: its displays, why its picture doesn't come, the picture with
/// who controls it, and the picture paused.
extension ViewerPresenter {
  /// Draws a session that was let in: its displays, then why its picture doesn't come, or Connecting until its first
  /// frame, or the picture.
  static func picture(_ state: inout ViewerChromeState, _ watching: Watching, _ facts: ChromeFacts) {
    nameDisplays(&state, watching, kept: facts.keptDisplay)
    if let stop = noPicture(watching, facts) {
      say(stop, in: &state)
      return
    }
    // Until a frame is drawn, the stage stays as it was: the Mac's page for a quick connect, Connecting once it has
    // taken a moment, so nothing flashes between the two or fades in before there is a picture to show. The Mac let
    // this one in, so Disconnect keeps its place in the header, the one way out: the picture may wait on that Mac
    // until the person disconnects, as while its display sleeps.
    guard watching.display != nil, watching.pictureShown, !watching.retrying else {
      let says = facts.connectingShown || watching.retrying
      state.status = ViewerWords.connectingState
      state.dot = .waiting
      state.message = says ? connecting(facts.name, still: facts.stillWaiting) : nil
      return
    }
    live(&state, watching, facts)
  }

  /// A picture that isn't live: dimmed, Reconnecting in the header, control coming back with the next picture if it was
  /// on; the chip says so over it once the pause has lasted, so a short one shows little. Only a Mac says that nothing
  /// typed is sent: an iPhone or iPad keeps it and sends it once the picture is back. Watch · Control stays as it was
  /// while control comes back, Control chosen, so a short pause doesn't grey it out and back; Watch then gives control
  /// back for good. Otherwise Control waits for the picture. No speaker shows over it.
  static func pause(_ state: inout ViewerChromeState, _ facts: ChromeFacts) {
    // A paused picture has no speaker: the sound it played is muted, and a press on it could reach the next link.
    state.sound = nil
    state.controlReturns = state.canControl && facts.mode == .controlling
    state.status = ViewerWords.reconnectingState
    state.dot = .waiting
    state.canControl = state.controlReturns
    state.mode = .watching
    state.note = nil
    state.dimmed = true
    guard facts.reconnectingShown else {
      return
    }
    state.reconnecting = ViewerWords.reconnecting
    if facts.stillWaiting {
      state.reconnectingDetail = ViewerWords.stillTrying(facts.name)
    } else if !facts.here.isTapped {
      state.reconnectingDetail = ViewerWords.reconnectingDetail
    }
  }

  // Each display's name, or its place where it has none. Those that share a name are numbered by their IDs, not their
  // places, so making another one the main display, which the Mac lists first, swaps no numbers; a number that would
  // give another display's own name is passed over.
  private static func names(of displays: [DisplayInfo]) -> [String] {
    let own = displays.enumerated()
      .map { index, display in display.name.isEmpty ? ViewerWords.display(index + 1) : display.name }
    var names = own
    for index in displays.indices.sorted(by: { displays[$0].id < displays[$1].id }) {
      let name = own[index]
      guard own.count(where: { $0 == name }) > 1 else {
        continue
      }
      var number = 1
      while own.contains(ViewerWords.display(name, number)) || names.contains(ViewerWords.display(name, number)) {
        number += 1
      }
      names[index] = ViewerWords.display(name, number)
    }
    return names
  }

  // The Mac's displays to choose from, once it has more than one, in the order the Mac lists them, and whether the one
  // shown is the one it always opens on.
  private static func nameDisplays(_ state: inout ViewerChromeState, _ watching: Watching, kept: KeptDisplay?) {
    guard watching.displays.count > 1 else {
      return
    }
    state.displays = zip(watching.displays, names(of: watching.displays))
      .map { DisplayChoice(id: $0.id, name: $1) }
    let shown = state.displays.first { $0.id == watching.display?.id } ?? state.displays.first
    state.shownDisplay = shown?.id
    state.opensOnShown = kept?.find(in: watching.displays)?.id == shown?.id
  }

  // Why the session's picture doesn't come, if something stops it. Only a locked Mac, a closed one, or one without
  // Screen Recording waits on someone there; any other stop can be tried again from here. A closed lid says so over
  // the lock and the stop it brings: a password typed then unlocks the Mac only until it sleeps again, seconds later.
  private static func noPicture(_ watching: Watching, _ facts: ChromeFacts) -> Said? {
    let name = facts.name
    if watching.lidClosed, watching.locked || watching.pictureProblem != nil || !watching.pictureShown {
      let message = ViewerMessage(
        device: facts.otherFigure,
        badge: orange(ViewerFigure.lidClosed),
        title: ViewerWords.lidClosed(name),
        body: ViewerWords.lidClosedBody(name),
        waiting: ViewerWords.waitingFor(name)
      )
      return Said(status: ViewerWords.lidClosedState, dot: .waiting, message: message)
    }
    if watching.unlockable {
      let message = ViewerMessage(
        device: facts.otherFigure,
        badge: orange(ViewerFigure.locked),
        title: ViewerWords.locked(name),
        body: ViewerWords.typePassword(name),
        unlock: UnlockEntry(
          placeholder: facts.unlockTry == .sending ? ViewerWords.unlocking(name) : ViewerWords.password,
          button: ViewerWords.unlock,
          footnote: ViewerWords.sentOnce(name),
          note: unlockNote(facts.unlockTry),
          isSending: facts.unlockTry == .sending || watching.silent
        )
      )
      return Said(status: ViewerWords.lockedState, dot: .waiting, message: message)
    }
    if watching.locked {
      return Said(status: ViewerWords.lockedState, dot: .waiting, message: lockedMessage(watching, facts))
    }
    if watching.pictureProblem == .screenRecordingOff {
      let message = ViewerMessage(
        device: facts.otherFigure,
        badge: orange(ViewerFigure.recording),
        title: ViewerWords.noPicture(name),
        body: ViewerWords.noPictureBody(name, here: facts.here),
        waiting: ViewerWords.waitingFor(name)
      )
      return Said(status: ViewerWords.waitingState(for: name, here: facts.here), dot: .waiting, message: message)
    }
    if watching.pictureProblem != nil {
      let message = ViewerMessage(
        device: facts.otherFigure,
        badge: grey(ViewerFigure.failed),
        title: ViewerWords.pictureStopped(name, here: facts.here),
        body: ViewerWords.pictureStoppedBody(name, here: facts.here),
        action: next(ViewerWords.tryAgain, .retryPicture),
        help: ViewerWords.pictureStoppedHelp(name, here: facts.here)
      )
      return Said(status: ViewerWords.noPictureState, message: message)
    }
    if watching.cantDecode {
      let message = ViewerMessage(
        device: facts.hereFigure,
        badge: grey(ViewerFigure.failed),
        title: ViewerWords.cantDecode(name, here: facts.here),
        body: ViewerWords.cantDecodeBody,
        action: next(ViewerWords.tryAgain, .retryPicture),
        help: ViewerWords.cantDecodeHelp(facts.here)
      )
      return Said(status: ViewerWords.noPictureState, message: message)
    }
    return nil
  }

  // A locked Mac this device can't unlock: why, as far as it is known, and where to change it while that is the
  // person's leave there. While reconnecting it isn't known yet, so nothing is blamed on the Mac's choice.
  private static func lockedMessage(_ watching: Watching, _ facts: ChromeFacts) -> ViewerMessage {
    let name = facts.name
    var message = ViewerMessage(
      device: facts.otherFigure,
      badge: orange(ViewerFigure.locked),
      title: ViewerWords.locked(name),
      body: ViewerWords.unlockItThere(name),
      waiting: ViewerWords.waitingToUnlock(name)
    )
    guard !facts.unlockUnknown else {
      return message
    }
    switch watching.control {
    case .allowed:
      message.body = ViewerWords.notAllowedToUnlock(name, here: facts.here)
      message.help = ViewerWords.allowOn(name, here: facts.here)
      message.helpPath = ViewerWords.unlockPath(facts.macs.thisDevice)
    case .needsAccessibility:
      message.body = ViewerWords.unlockNeedsAccessibility(name, here: facts.here)
    case .watchOnly:
      message.body = ViewerWords.watchOnlyLocked(name, here: facts.here)
    }
    return message
  }

  // The picture shows: its stats, who controls it and why not, and what the device saves.
  private static func live(_ state: inout ViewerChromeState, _ watching: Watching, _ facts: ChromeFacts) {
    state.hasPicture = true
    if state.showsStats {
      let device = deviceLines(facts)
      state.statsLines = stats(watching, device: device)
      state.padStats = padStats(watching, device: device, here: facts.here)
    }
    state.canControl = watching.control == .allowed
    state.mode = state.canControl ? facts.mode : .watching
    state.status =
      !state.canControl
      ? ViewerWords.watchingOnlyState
      : state.mode == .controlling ? ViewerWords.controlling : ViewerWords.watching
    state.dot = state.mode == .controlling ? .acting : .live
    switch watching.control {
    case .needsAccessibility:
      state.note = ViewerWords.needsAccessibility(facts.name)
    case .watchOnly:
      state.note = ViewerWords.watchOnly(facts.name)
    case .allowed:
      state.note = facts.passingNote
    }
    state.sound = sound(watching.sound, name: facts.name)
    if let saving = facts.saving {
      state.saving = savingMark(saving, here: facts.here)
      state.savingCard = savingCard(saving, name: facts.name, here: facts.here)
      // Why the picture is slower gives way to a note already there.
      if state.note == nil, let note = saving.note {
        state.note = ViewerWords.savingNote(note, name: facts.name, here: facts.here)
        state.noteSaysHeat = true
      }
    }
  }

  // Under the password field: why the last try left the Mac locked, or couldn't go.
  private static func unlockNote(_ unlockTry: UnlockTry) -> String? {
    switch unlockTry {
    case .stillLocked: ViewerWords.stillLocked
    case .cantSend: ViewerWords.cantType
    case .ready, .sending: nil
    }
  }
}
