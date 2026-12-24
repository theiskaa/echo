extension MobileStageState {
  /// What Open in the menu bar does: opens the Mac whose page shows, or opens it again where its visit ended. Nil on
  /// any other page, and where the page's own button can't be pressed or says first what to know before pairing again.
  package var open: MainEvent? {
    switch self {
    case .mac(let shown):
      shown.page.canOpen && shown.otherKey == nil ? .open(id: shown.page.id) : nil
    case .message(let message):
      [message.action, message.secondary].contains { $0?.event == .again } ? .viewer(.again) : nil
    case .welcome, .add, .connecting, .picture, .ground:
      nil
    }
  }
}
