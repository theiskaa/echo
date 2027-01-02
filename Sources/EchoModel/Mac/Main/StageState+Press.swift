extension StageState {
  /// What the card's button for the Mac shown does: Open or Look Again on its page, Look Again on the pair page, or
  /// what a visit that ended offers to open it again. Nil while there is none, and while it can't be pressed.
  package var press: MainEvent? {
    switch self {
    case .mac(let page):
      if let look = page.look {
        look.press
      } else {
        page.canOpen ? .open(id: page.id) : nil
      }
    case .pair(let page):
      page.nearby?.main.map { .open(id: $0) } ?? page.look?.press
    case .message(let message):
      [message.action, message.secondary].contains { $0?.event == .again } ? .viewer(.again) : nil
    case .reading, .connecting, .picture:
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
