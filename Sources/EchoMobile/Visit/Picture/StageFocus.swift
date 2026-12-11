/// Whether the stage's window has the keys and the person's fingers, so input may go to the Mac: while it is the key
/// window, or while no other scene of the app that is in front holds the key. Another window of the stage's own scene
/// taking the key, as the system's windows for menus, text input or a sheet do, never takes control away; another of
/// Echo's windows in front with the key, on an iPad showing two, does. Pure.
nonisolated enum StageFocus {
  /// Whether the stage's window has the keys.
  ///
  /// - Parameters:
  ///   - windowIsKey: Whether its window is the key window.
  ///   - otherSceneHasKey: Whether another of the app's scenes, in front and active, has a key window.
  /// - Returns: Whether it has them.
  static func has(windowIsKey: Bool, otherSceneHasKey: Bool) -> Bool {
    windowIsKey || !otherSceneHasKey
  }
}
