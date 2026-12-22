extension StageState {
  /// What the button that opens the Mac shown does: Open or Look Again on its page, or what a visit that ended offers
  /// to open it again. Nil while there is none, and while it can't be pressed.
  package var press: MainEvent? {
    switch self {
    case .mac(let page):
      if let look = page.look {
        look.isLooking ? nil : .lookAgain
      } else {
        page.canOpen ? .open(id: page.id) : nil
      }
    case .message(let message):
      [message.action, message.secondary].contains { $0?.event == .again } ? .viewer(.again) : nil
    case .pair, .connecting, .picture:
      nil
    }
  }

  /// Whether the card says how a visit ended, which Close and Esc put away.
  package var hasEnded: Bool {
    guard case .message(let message) = self else {
      return false
    }
    return message.escape == .close
  }
}
