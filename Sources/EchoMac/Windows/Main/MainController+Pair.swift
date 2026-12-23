/// Pair…, from its row in the sidebar and from File.
extension MainController {
  /// Whether the card shows the pair page, or asks before leaving the Mac open for it, so Pair… with the window in
  /// front would change nothing.
  var pairingShows: Bool {
    if case .pair = state.stage { true } else { prompting && session.switching?.picked == .add }
  }

  /// Leaves the Mac open for the pair page, once the person said Leave to its question: as Disconnect leaves it, full
  /// screen and all, before the window's own state changes, so nothing over its picture is put away while it is open.
  func leaveToPair() {
    send(.viewer(.leave))
    var next = session
    next.chosen = .add
    next.switching = nil
    session = next
  }
}
