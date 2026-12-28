/// Pair…, from its row in the sidebar and from File.
extension MainController {
  /// Whether the card shows the pair page as asked for, or asks before leaving the Mac open for it, so Pair… with the
  /// window in front would change nothing. Where ↑ or ↓ only came to the page, Pair… takes VoiceOver to its title.
  var pairingShows: Bool {
    if case .pair(let page) = state.stage { page.isAsked } else { prompting && session.switching?.picked == .add }
  }

  /// The person asked to add a Mac, with the window in front: the pair page, or the introduction's page that shows.
  func addMac() {
    if !preferences.isIntroducing {
      send(.select(.add))
    }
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
