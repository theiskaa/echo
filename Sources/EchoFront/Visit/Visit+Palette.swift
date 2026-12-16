import EchoViewer

/// The visit as the command palette reads it, and the bring it asks for.
extension Visit {
  /// Where the visit stands, as the palette tells which rows run; nil with no visit under way.
  package var paletteStanding: PaletteStanding? {
    guard state.opened != nil else {
      return nil
    }
    switch state.phase {
    case .connecting, .waiting:
      return .opening
    case .reconnecting:
      return .reconnecting
    case .ended:
      return nil
    case .connected(let watching):
      if watching.locked {
        return .locked
      }
      switch watching.control {
      case .watchOnly:
        return .watchOnly
      case .needsAccessibility:
        return .needsAccessibility
      case .allowed:
        return state.mode == .controlling ? .controlling : .watching
      }
    }
  }

  /// Brings what was copied on the Mac, as the palette's row asks: the let go goes now, and a moment later, if nothing
  /// was copied there since `since` and no offer shows, the note says so (``NothingNewRule``). Only while controlling.
  ///
  /// - Parameter since: ``copiesHeard`` as the palette opened, whose own let go may have brought a copy already.
  package func bringCopied(heardSince since: Int) {
    guard state.mode == .controlling, let serial = state.opened?.serial else {
      return
    }
    bringCopied()
    bringWaits?.cancel()
    // Unstructured: the note waits a moment for what the Mac sends; cancelled by the next bring.
    bringWaits = Task { [weak self, clock] in
      guard (try? await clock.sleep(for: NothingNewRule.wait)) != nil, let self, self.state.opened?.serial == serial,
        let name = self.shown?.chrome.name,
        NothingNewRule.says(heard: self.copiesHeard - since, fetchShows: self.files?.shown.fetch != nil)
      else {
        return
      }
      self.say(PaletteWords.nothingNew(name))
    }
  }
}
