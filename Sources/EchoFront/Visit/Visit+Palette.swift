import EchoViewer

/// The visit as the command palette reads it, and the bring it asks for.
extension Visit {
  /// Where the visit stands as its picture shows it, as the palette tells which rows run; nil with no visit under way.
  package var paletteStanding: PaletteStanding? {
    guard state.opened != nil, let shown else {
      return nil
    }
    return PaletteStanding.of(state.phase, chrome: shown.chrome)
  }

  /// The visit as the palette lists its rows, while it is under way; nil without one, or once it ended.
  package var paletteVisit: PaletteVisit? {
    guard let shown, !shown.ended, let standing = paletteStanding, let leave = leaveTitle else {
      return nil
    }
    return PaletteVisit(
      name: shown.chrome.name,
      standing: standing,
      viewer: menu,
      displays: shown.chrome.displays,
      shownDisplay: shown.chrome.shownDisplay,
      leave: leave,
      named: named
    )
  }

  /// Brings what was copied on the Mac, as the palette's row asks. Files the Mac offered already, waiting for Bring as
  /// the palette's open let go of the Mac, come now, by Bring's own path. A copy that came since `since` came already,
  /// by itself, and nothing more is asked for, so no later copy comes as asked. Otherwise the let go goes now, and a
  /// line says the Mac is asked until its answer comes, or, once the Mac says nothing went or its answer could no
  /// longer come (``NothingNewRule``), that nothing new came. While watching, Echo takes control for it first,
  /// where the person sees it, as a visit only watched never takes what was copied there, and never while something
  /// covers the picture; on a Mac, only while controlling.
  ///
  /// - Parameter since: ``copiesHeard`` as the palette opened, whose own let go may have brought a copy already.
  package func bringCopied(heardSince since: Int) {
    if state.mode == .watching, TakeReason.takes(on: front.facts().here), !covered {
      takeControl(for: .bring)
    }
    guard state.mode == .controlling, let serial = state.opened?.serial,
      let name = shown?.chrome.name.inSentence
    else {
      return
    }
    // A bring before this one stops waiting, and its line goes with it, whatever this one says.
    bringAnswered()
    if files?.bring(since: input?.count ?? .zero) == true || copiesHeard != since {
      return
    }
    bringCopied()
    guard NothingNewRule.says(heard: copiesHeard - since, fetchShows: files?.shown.fetch != nil) else {
      return
    }
    let asking = PaletteWords.asking(name)
    notePasses.stop()
    state.show(note: asking)
    redraw()
    // The line waits as long as the Mac's answer may take, as a Mac from before never says nothing went; ended by that
    // answer, the next bring or the visit's end, even once its time ran out, while its turn on the main actor still
    // waits.
    bringWaits.start(for: NothingNewRule.wait) { [weak self] in
      guard let self, state.opened?.serial == serial else {
        return
      }
      bringOver(name)
    }
    bringNote = asking
    bringSince = since
  }

  /// The Mac said the let go sent nothing copied there: a bring waiting says at once what it would once its time ran
  /// out.
  func bringFoundNothing() {
    guard bringWaits.isHolding, let name = shown?.chrome.name.inSentence else {
      return
    }
    bringOver(name)
  }

  // A bring waiting is answered by nothing: that nothing new came, or, while the Mac may not read what is copied there,
  // which it says once a session, how to let it; unless a copy, an offer or a fetch came since, which tells the rest.
  // The line saying it is asked goes either way.
  private func bringOver(_ name: String) {
    bringWaits.stop()
    guard let asking = bringNote else {
      return
    }
    guard NothingNewRule.says(heard: copiesHeard - bringSince, fetchShows: files?.shown.fetch != nil) else {
      stopAsking(asking)
      return
    }
    bringNote = nil
    let unread = state.watched?.clipboardNotAllowed == true
    say(unread ? ViewerWords.clipboardNotAllowed(name) : PaletteWords.nothingNew(name))
  }

  /// The Mac answered a bring with a copy, an offer or a failure to read, or another bring takes its place: the line
  /// saying it is asked goes, the card, the clipboard or the note telling the rest.
  func bringAnswered() {
    guard bringWaits.isHolding, let asking = bringNote else {
      return
    }
    bringWaits.stop()
    stopAsking(asking)
  }

  // The visit's hold on the Mac ends, by itself or as it is left or paused: a bring still asked stops waiting, and its
  // line goes without a word, so neither is left for the visit opened again under the same serial.
  func bringEnds() {
    bringWaits.stop()
    if let asking = bringNote, state.passingNote == asking {
      state.notePassed()
    }
    bringNote = nil
  }

  // The line saying the Mac is asked goes, unless another note took its place.
  private func stopAsking(_ asking: String) {
    bringNote = nil
    guard state.passingNote == asking else {
      return
    }
    state.notePassed()
    redraw()
  }
}
