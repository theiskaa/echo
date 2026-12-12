import EchoLink
import EchoUI

/// A Mac's page, as every front end shows it beside its row.
package enum MacPagePresenter {
  /// A Mac's page, in the order the row decides its state: being opened, open here, answering with another key,
  /// offline, out of reach, not shared, shared, or not yet asked. Under a Mac that can be opened, how it is reached,
  /// and when it was last opened, or for one never paired, that opening it asks.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as found.
  ///   - row: Its row, from ``MacRowPresenter/row(_:look:opening:visiting:)``.
  ///   - facts: What the page says beyond its row.
  ///   - opening: The address of the Mac being opened, if any.
  ///   - visiting: The address of the Mac open here, if any.
  ///   - edit: What the pencil beside its name says; nil draws no pencil.
  ///   - editor: The editor, if a Mac is being changed; the page carries it while this Mac is changed from its page.
  ///   - saysOpened: Whether the note under Open says when a paired Mac was last opened; a front end that says it
  ///     elsewhere on the page leaves it out.
  /// - Returns: The page.
  package static func page(
    _ mac: ListedMac,
    row: PanelMac,
    facts: PageFacts,
    opening: String?,
    visiting: String?,
    edit: String?,
    editor: MacEditorState? = nil,
    saysOpened: Bool = true
  ) -> MacPageState {
    let opened = facts.lastOpened[mac.choiceID] ?? facts.lastOpened[mac.id]
    let lastOpened =
      saysOpened ? LastOpenedWords.note(opened, here: facts.here, now: facts.now, calendar: facts.calendar) : nil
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
      editor: editor?.shows(.mac(mac.id), at: .onPage) == true ? editor : nil
    )
    let ready = ViewerBadge(symbol: ViewerFigure.ready, tone: .ready)
    let away = ViewerBadge(symbol: ViewerFigure.away, tone: .ended)
    let caution = ViewerBadge(symbol: ViewerFigure.caution, tone: .waiting)
    if opening == mac.id {
      (page.badge, page.line, page.canOpen) = (ready, route, false)
    } else if visiting == mac.id {
      (page.badge, page.line, page.open) = (ready, route, MacWords.show(row.name.inSentence))
    } else if mac.otherKey {
      (page.badge, page.line, page.open, page.note) = (caution, row.detail, row.open, nil)
    } else if mac.online == false {
      (page.badge, page.line, page.open, page.note) = (away, row.detail, MacWords.offlineButton, MacWords.wakeIt)
    } else if mac.isOutOfReach {
      (page.badge, page.line) = (away, row.detail)
    } else if mac.sharing == false {
      (page.badge, page.line, page.open, page.note) = (away, row.detail, MacWords.notSharingButton, row.hint)
    } else if mac.sharing == true {
      (page.badge, page.line) = (ready, route)
    } else {
      page.line = row.detail
    }
    return page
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
