import EchoLink
import EchoModel

/// A Mac's page, as every front end shows it beside its row.
package enum MacPagePresenter {
  /// A Mac's page, in the order the row decides its state: answering with another key, offline, out of reach, not
  /// shared, shared, or not yet asked. Under a Mac that can be opened, how it is reached, and when it was last opened,
  /// or for one never paired, that opening it asks. A Mac opened from this device says when it was last opened and
  /// where it is reached in its facts instead. While the Mac is being opened, for the moment until the visit shows, its
  /// page stays as it stood, but for the button, greyed out. Under one out of reach the note says what to check there.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - row: Its row, from ``MacRowPresenter/row(_:look:opening:visiting:)``.
  ///   - facts: What the page says beyond its row.
  ///   - opening: The address of the Mac being opened, if any.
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
    // On a Mac never paired, that opening it asks there; on any other, when it was last opened. One out of reach has
    // its own, below.
    let note = facts.unpaired.contains(mac.id) ? MacWords.asksToAllow(here: facts.here) : lastOpened
    let availability = MacAvailability.of(mac)
    let (badge, line, dot): (ViewerBadge?, String, PanelMac.Dot?) =
      switch status {
      case .badged: (Self.badge(availability), Self.line(availability, route: route), nil)
      case .line(let line): (nil, line, row.dot)
      }
    var page = MacPageState(
      id: mac.id,
      choiceID: mac.choiceID,
      symbol: row.symbol,
      badge: badge,
      name: row.name,
      line: line,
      dot: dot,
      open: row.open,
      canOpen: row.canOpen,
      isDimmed: row.isDimmed,
      note: note,
      edit: edit,
      editor: editor?.shows(.mac(mac.id), at: .onPage) == true ? editor : nil,
      facts: opened
    )
    switch availability {
    case .otherKey, .offline, .notSharing:
      page.note = nil
    case .outOfReach:
      let isRouted = facts.openedHere[mac.id]?.routes.isEmpty == false
      let name = row.name.inSentence
      page.note = isRouted ? ViewerWords.cantReachRoutedBody(name) : ViewerWords.cantReachBody(name)
    case .opening, .visiting, .sharing, .unknown:
      break
    }
    if opening == mac.id {
      // The word the button had as it was pressed, whatever the row says meanwhile.
      (page.open, page.canOpen) = (availability == .otherKey ? MacWords.check : MacWords.open, false)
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

  // The line under the name: how the Mac is reached while it can be opened, once a look has told; what helps while it
  // is offline or not shared; else its state, as its row says it.
  private static func line(_ availability: MacAvailability, route: String?) -> String {
    switch availability {
    case .opening, .visiting, .sharing: route ?? MacWords.ready
    case .offline: MacWords.offlineWakeIt
    case .notSharing: MacWords.notSharingTurnOn
    case .otherKey: MacWords.otherKey
    case .outOfReach: MacWords.cantReach
    case .unknown: MacWords.looking
    }
  }

  private static func route(_ route: MacRoute) -> String {
    switch route {
    case .tailnet: MacWords.reachedOverTailscale
    case .network: MacWords.onThisNetwork
    }
  }
}
