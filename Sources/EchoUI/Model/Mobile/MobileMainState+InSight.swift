extension MobileMainState {
  /// Whether the visit is in sight with the whole window: its picture has the window and, in a window one column
  /// wide, its page is the one in front. With the list in front there, the list has its status bar.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether the visit is in sight.
  func visitInSight(oneColumn: Bool) -> Bool {
    isOnStage && (!oneColumn || front == .page)
  }

  /// Whether the person controls the Mac on the picture in sight, as the picture's chrome says.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  /// - Returns: Whether they do.
  func controlInSight(oneColumn: Bool) -> Bool {
    visitInSight(oneColumn: oneColumn) && picture?.chrome.mode == .controlling
  }
}
