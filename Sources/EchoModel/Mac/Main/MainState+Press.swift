extension MainState {
  /// What a double-click on a Mac's row does, and Pair at its end: presses the button that opens it
  /// (``StageState/press``), or opens it again where its visit ended with no such button. Nil while the card shows
  /// anything but that Mac, as after a click that asked about leaving the one open.
  ///
  /// - Parameter row: The row, by its Mac's id.
  /// - Returns: The event.
  package func press(row: String) -> MainEvent? {
    guard sidebar.selected == .mac(row) else {
      return nil
    }
    return stage.press ?? (stage.hasEnded ? .open(id: row) : nil)
  }
}
