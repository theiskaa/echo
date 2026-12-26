extension HomeRowAction {
  /// What a tap on the Mac `id` sends: Open for a tap that opens or pairs; choosing it otherwise, which shows its page,
  /// or the visit to it where it stands.
  ///
  /// - Parameter id: The Mac's row's id.
  /// - Returns: The event.
  func event(for id: String) -> MainEvent {
    switch self {
    case .open, .switchTo, .pair(_, opens: true): .open(id: id)
    case .page, .busy, .pair(_, opens: false): .select(.mac(id))
    }
  }
}
