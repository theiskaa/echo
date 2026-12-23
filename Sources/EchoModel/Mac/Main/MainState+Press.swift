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

  /// What Open in the menus does: opens the Mac chosen, or opens it again where its visit ended. Nil with none chosen,
  /// one that can't be opened now, and while one is open.
  package var open: MainEvent? {
    guard case .mac(let row) = sidebar.selected, let press = press(row: row), press != .lookAgain else {
      return nil
    }
    return press
  }
}
