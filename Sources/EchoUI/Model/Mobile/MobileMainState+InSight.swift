extension MobileMainState {
  /// Whether the picture is in sight, so it has the whole window: the stage has it and, in a window one column wide,
  /// its page is the one in front. With the list in front there, the list has its status bar.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether the picture is in sight.
  func pictureInSight(oneColumn: Bool) -> Bool {
    stage == .picture && (!oneColumn || front == .page)
  }
}
