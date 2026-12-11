import EchoFront
import EchoLink
import EchoUI

extension MainPresenter {
  /// The card for the row chosen: the Mac's page with its name and state in the header; the page for adding a Mac;
  /// or, with no Mac listed, what to do on the other Mac.
  ///
  /// - Parameters:
  ///   - selected: The row chosen.
  ///   - panel: What the menu bar panel draws, whose rows have the Macs' words.
  ///   - macs: The Macs listed, as found.
  ///   - facts: What the Macs' pages say beyond their rows.
  ///   - canLook: Whether a look for the other Macs can help now: not without this Mac's key, nor while one runs.
  ///   - opening: The address of the Mac being opened, if any.
  ///   - visiting: The address of the Mac open here, if any.
  ///   - editor: The editor, if a Mac is being changed, which the Mac's page carries while it is changed from there.
  /// - Returns: The header and the stage.
  static func page(
    _ selected: SidebarItem?,
    panel: PanelState,
    macs: [ListedMac],
    facts: PageFacts,
    canLook: Bool,
    opening: String?,
    visiting: String?,
    editor: MacEditorState?
  ) -> (HeaderState, StageState) {
    guard case .mac(let id) = selected,
      let mac = macs.first(where: { $0.id == id }),
      let row = panel.macs.first(where: { $0.id == id })
    else {
      let title = selected == .add ? MacWords.addMacTitle : panel.isLooking ? panel.lookingTitle : panel.emptyTitle
      let empty = EmptyPageState(
        title: title,
        detail: MainWords.noMacsDetail,
        openSetup: panel.openSetup,
        lookAgain: canLook ? MacWords.lookAgain : nil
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
    let page = MacPagePresenter.page(
      mac,
      row: row,
      facts: facts,
      opening: opening,
      visiting: visiting,
      edit: MacEditorWords.editLook,
      editor: editor
    )
    return (header, .mac(page))
  }

  private static func dot(_ dot: PanelMac.Dot) -> ViewerDot {
    switch dot {
    case .live: .live
    case .caution: .waiting
    case .open: .acting
    }
  }
}
