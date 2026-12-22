import EchoLink
import EchoModel

/// A Mac's page, as every front end shows it beside its row.
package enum MacPagePresenter {
  /// A Mac's page, in the order the row decides its state: being opened, open here, answering with another key,
  /// offline, out of reach, not shared, shared, or not yet asked. Under a Mac that can be opened, how it is reached,
  /// and when it was last opened, or for one never paired, that opening it asks. A Mac opened from this device says
  /// when it was last opened and where it is reached in its facts instead.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - row: Its row, from ``MacRowPresenter/row(_:look:opening:visiting:)``.
  ///   - facts: What the page says beyond its row.
  ///   - opening: The address of the Mac being opened, if any.
  ///   - visiting: The address of the Mac open here, if any.
  ///   - edit: What the pencil beside its name says; nil draws no pencil.
  ///   - editor: The editor, if a Mac is being changed; the page carries it while this Mac is changed from its page.
  ///   - saysOpened: Whether the note under Open says when a Mac with no facts was last opened; a front end that says
  ///     it elsewhere on the page leaves it out.
  ///   - status: How the page says where the Mac stands: with a badge, or with the row's dot before a line of the
  ///     front end's own.
  /// - Returns: The page.
  package static func page(
    _ mac: ListedMac,
    row: PanelMac,
    facts: PageFacts,
    opening: String?,
    visiting: String?,
    edit: String?,
    editor: MacEditorState? = nil,
    saysOpened: Bool = true,
    status: MacPageStatus = .badged
  ) -> MacPageState {
    let opened = facts.openedHere[mac.id].map { Self.facts(mac, paired: $0, facts: facts) }
    let lastOpened =
      saysOpened && opened == nil
      ? LastOpenedWords.note(facts.opened(mac), here: facts.here, now: facts.now, calendar: facts.calendar) : nil
    let route = facts.routes[mac.id].map(Self.route)
    let note = Self.note(mac, row: row, facts: facts, lastOpened: lastOpened)
    var page = MacPageState(
      id: mac.id,
      symbol: row.symbol,
      badge: nil,
      name: row.name,
      line: nil,
      // While another Mac is open here, opening this one leaves it, as its row says.
      open: visiting == nil ? MacWords.open(row.name.inSentence) : row.open,
      canOpen: row.canOpen,
      isDimmed: row.isDimmed,
      note: note,
      edit: edit,
      editor: editor?.shows(.mac(mac.id), at: .onPage) == true ? editor : nil,
      facts: opened
    )
    let availability = MacAvailability.of(mac, opening: opening == mac.id, visiting: visiting == mac.id)
    switch availability {
    case .opening:
      page.canOpen = false
    case .visiting:
      page.open = MacWords.show(row.name.inSentence)
    case .otherKey:
      (page.open, page.note) = (row.open, nil)
    case .offline:
      (page.open, page.note) = (MacWords.offlineButton, nil)
    case .notSharing:
      (page.open, page.note) = (MacWords.notSharingButton, row.hint)
    case .outOfReach, .sharing, .unknown:
      break
    }
    switch status {
    case .badged:
      (page.badge, page.line) = (badge(availability), line(availability, row: row, route: route))
    case .line(let line):
      (page.dot, page.line) = (row.dot, line)
    }
    return page
  }

  // When a Mac opened from here was last opened, and where it is reached: where its key answered, else the address it
  // was opened at; never where it is only listed, nor a route it told.
  private static func facts(_ mac: ListedMac, paired: PairedMac, facts: PageFacts) -> MacPageFactsState {
    MacPageFactsState(
      lastOpened: MacWords.lastOpened,
      opened: LastOpenedWords.value(facts.opened(mac), now: facts.now, calendar: facts.calendar),
      address: MacWords.address,
      reachedAt: facts.shownAddresses[mac.id] ?? paired.address ?? ""
    )
  }

  // The badge on the icon's corner: ready while it can be opened, a caution while it answers with another key, away
  // while it can't be reached; none for one offline, drawn faded, nor while nothing is known.
  private static func badge(_ availability: MacAvailability) -> ViewerBadge? {
    switch availability {
    case .opening, .visiting, .sharing: ViewerBadge(symbol: ViewerFigure.ready, tone: .ready)
    case .otherKey: ViewerBadge(symbol: ViewerFigure.caution, tone: .waiting)
    case .outOfReach, .notSharing: ViewerBadge(symbol: ViewerFigure.away, tone: .ended)
    case .offline, .unknown: nil
    }
  }

  // The line under the name: how the Mac is reached while it can be opened, what helps while it is offline, else what
  // its row says.
  private static func line(_ availability: MacAvailability, row: PanelMac, route: String?) -> String? {
    switch availability {
    case .opening, .visiting, .sharing: route
    case .offline: MacWords.offlineWakeIt
    case .otherKey, .outOfReach, .notSharing, .unknown: row.detail
    }
  }

  private static func route(_ route: MacRoute) -> String {
    switch route {
    case .tailnet: MacWords.reachedOverTailscale
    case .network: MacWords.onThisNetwork
    }
  }

  // Under Open: on a Mac never paired, that opening it asks the Mac, and also that Allow is clicked there when it was
  // found on Tailscale, as the person may be away from it; on any other, when it was last opened.
  private static func note(_ mac: ListedMac, row: PanelMac, facts: PageFacts, lastOpened: String?) -> String? {
    guard facts.unpaired.contains(mac.id) else {
      return lastOpened
    }
    let name = row.name.inSentence
    if facts.routes[mac.id] == .tailnet {
      return MacWords.asksToAllowThere(name, here: facts.here)
    }
    return MacWords.asksToAllow(name, here: facts.here)
  }
}
