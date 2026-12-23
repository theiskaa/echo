/// Pair… from File, beside its row in the sidebar.
extension MainController {
  /// Whether the card shows the pair page, so Pair… with the window in front would change nothing.
  var pairingShows: Bool {
    if case .pair = state.stage { true } else { false }
  }
}
