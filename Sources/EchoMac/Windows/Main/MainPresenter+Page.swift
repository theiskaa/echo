import EchoFront
import EchoLink
import EchoUI

extension MainPresenter {
  /// The card for the row chosen: the Mac's page; or the pair page, for "Pair…" and with no Mac listed. The page and
  /// its row say which Mac it is, so nothing stands in the title band over either (``noHeader``). A Mac opened from
  /// here offers Forget… last on its page.
  ///
  /// - Parameters:
  ///   - selected: The row chosen.
  ///   - facts: What the window draws from, with the rows as the visit marks its own, and the Macs being opened and
  ///     open here by their rows.
  ///   - editor: The editor, if a Mac is being changed, which the Mac's page carries while it is changed from there.
  ///   - asksToPair: Whether the person asked for the pair page.
  /// - Returns: The stage.
  static func page(
    _ selected: SidebarItem?,
    _ facts: MainFacts,
    editor: MacEditorState?,
    asksToPair: Bool
  ) -> StageState {
    guard case .mac(let id) = selected,
      let mac = facts.macs.first(where: { $0.id == id }),
      let row = facts.panel.macs.first(where: { $0.id == id })
    else {
      return facts.canLook && facts.macsKnown == nil ? .reading : .pair(pair(facts, isAsked: asksToPair))
    }
    var page = MacPagePresenter.page(
      mac,
      row: row,
      facts: facts.pages,
      opening: facts.opening,
      edit: MacEditorWords.editLook,
      editor: editor
    )
    page.look = look(for: mac, facts)
    page.forget = forget(mac, facts)
    return .mac(page)
  }

  /// The header with nothing in it, over a Mac's page and the pair page.
  static let noHeader = HeaderState(name: "", status: "", dot: nil, controls: nil, leave: nil, pulse: 0)

  // Look Again in Open's place for a Mac that is offline or not shared.
  private static func look(for mac: ListedMac, _ facts: MainFacts) -> LookAgainState? {
    switch MacAvailability.of(mac, opening: facts.opening == mac.id, visiting: facts.visiting == mac.id) {
    case .offline, .notSharing:
      lookAgain(facts)
    case .opening, .visiting, .otherKey, .outOfReach, .sharing, .unknown:
      nil
    }
  }

  /// Forget… for a Mac opened from here, on its page and in its row's menu, saying what follows in the words of its
  /// card in Settings; for a Mac let in here too, also that it still is, and where to end that; for the Mac open here,
  /// also that it is left first. None for any other Mac.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as listed.
  ///   - facts: What the window draws from.
  /// - Returns: Forget…, or nil for a Mac never opened from here.
  static func forget(_ mac: ListedMac, _ facts: MainFacts) -> MacForgetState? {
    guard let paired = facts.pages.openedHere[mac.id] else {
      return nil
    }
    let name = facts.looks.look(of: paired)
      .shownName(own: paired.name)
    var detail = SettingsWords.stopOpeningDetail(name)
    if paired.mayConnectHere {
      detail = MainWords.stillOpens(
        name,
        controls: paired.mayControl,
        shared: facts.panel.isSharing,
        then: detail
      )
    }
    let leaves = ForgetRule.endsVisit(mac, visit: facts.visit)
    return MacForgetState(
      title: MacWords.forgetAsking,
      question: MacWords.forgetQuestion(name),
      detail: leaves ? MainWords.leavesFirst(name, then: detail) : detail,
      confirm: MacWords.forget,
      event: .forgetOpened(paired.rowID)
    )
  }
}
