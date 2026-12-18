extension KeyRowEditorState {
  /// The line under the row as it lays out: that every key fits, or, with either number of cards, that the middle
  /// scrolls.
  ///
  /// - Parameter mode: How the row laid out.
  /// - Returns: The line.
  func line(for mode: KeyRowMode) -> String {
    mode == .fits ? fits : scrolls
  }
}
