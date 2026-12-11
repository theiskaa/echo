extension HomeRowAction {
  /// What a tap on the row of the Mac `id` sends: Open for a row that opens; choosing it otherwise, which shows its
  /// page, or the visit to it where it stands.
  ///
  /// - Parameter id: The row's id.
  /// - Returns: The event.
  func event(for id: String) -> MainEvent {
    switch self {
    case .open: .open(id: id)
    case .page, .busy: .select(.mac(id))
    }
  }
}
