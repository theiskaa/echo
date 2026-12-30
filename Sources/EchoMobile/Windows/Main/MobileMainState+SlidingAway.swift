import EchoUI

extension MobileMainState {
  /// The window with its page as it stood before it was left: one column wide the home comes in front as the page
  /// slides away, so the picture of a Mac just left and its keys, or how its visit ended, go as they were, never
  /// giving way on the way to what stands there next.
  ///
  /// - Parameter before: The window as it was.
  /// - Returns: The window now, with that page.
  func slidingAway(as before: MobileMainState) -> MobileMainState {
    var state = self
    state.stage = before.stage
    state.bar = before.bar
    state.picture = before.picture
    state.keys = before.keys
    state.strip = before.strip
    state.windowItems = before.windowItems
    state.fullScreen = before.fullScreen
    return state
  }
}
