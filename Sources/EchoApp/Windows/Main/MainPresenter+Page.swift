import EchoFront
import EchoLink
import EchoUI

extension MainPresenter {
  /// The card for the row chosen: the Mac's page with its name and state in the header; the page for adding a Mac;
  /// or, with no Mac listed, what to do on the other Mac. A Mac opened from here offers Forget… last on its page, and
  /// the open Mac's page shows a still of its screen while its visit shows a picture.
  ///
  /// - Parameters:
  ///   - selected: The row chosen.
  ///   - facts: What the window draws from, with the rows as the visit marks its own, and the Macs being opened and
  ///     open here by their rows.
  ///   - editor: The editor, if a Mac is being changed, which the Mac's page carries while it is changed from there.
  /// - Returns: The header and the stage.
  static func page(_ selected: SidebarItem?, _ facts: MainFacts, editor: MacEditorState?) -> (HeaderState, StageState) {
    let panel = facts.panel
    guard case .mac(let id) = selected,
      let mac = facts.macs.first(where: { $0.id == id }),
      let row = panel.macs.first(where: { $0.id == id })
    else {
      let title = selected == .add ? MacWords.addMacTitle : panel.isLooking ? panel.lookingTitle : panel.emptyTitle
      let empty = EmptyPageState(
        title: title,
        detail: MainWords.noMacsDetail,
        openSetup: panel.openSetup,
        lookAgain: facts.canLook && !facts.looking ? MacWords.lookAgain : nil
      )
      return (HeaderState(name: "", status: "", dot: nil, controls: nil, leave: nil, pulse: 0), .empty(empty))
    }
    let header = HeaderState(
      name: row.name,
      status: row.detail,
      dot: row.dot.map(dot),
      controls: nil,
      leave: nil,
      pulse: 0
    )
    var page = MacPagePresenter.page(
      mac,
      row: row,
      facts: facts.pages,
      opening: facts.opening,
      visiting: facts.visiting,
      edit: MacEditorWords.editLook,
      editor: editor
    )
    page.forget = forget(mac, facts)
    page.showsStill = facts.visit.map { $0.visits(mac) && HomeLive.picture(of: $0) != nil } ?? false
    return (header, .mac(page))
  }

  /// Forget… for a Mac opened from here, on its page and in its row's menu, asking with Settings' question and words;
  /// for the Mac open here, also that it is left first. None for any other Mac.
  ///
  /// - Parameters:
  ///   - mac: The Mac, as listed.
  ///   - facts: What the window draws from.
  /// - Returns: Forget…, or nil for a Mac never opened from here.
  static func forget(_ mac: ListedMac, _ facts: MainFacts) -> MacForgetState? {
    guard let paired = facts.pages.openedHere[mac.id] else {
      return nil
    }
    let leaves = ForgetRule.endsVisit(mac, visit: facts.visit)
    let remembered = RememberedMacPresenter.opened(
      paired,
      id: paired.openedRowID,
      forgets: paired.rowID,
      detail: paired.address ?? "",
      looks: facts.looks
    ) { shown in
      let detail = SettingsWords.forgetOpenedDetail
      return (MacWords.forgetQuestion(shown), leaves ? MainWords.leavesFirst(shown, then: detail) : detail)
    }
    return MacForgetState(title: MacWords.forgetAsking, confirm: MacWords.forget, mac: remembered)
  }

  private static func dot(_ dot: PanelMac.Dot) -> ViewerDot {
    switch dot {
    case .live: .live
    case .caution: .waiting
    case .open: .acting
    }
  }
}
