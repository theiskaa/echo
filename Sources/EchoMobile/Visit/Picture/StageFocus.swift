/// Whether the stage's window has the keys and the person's fingers, so input may go to the Mac: while it is the key
/// window, or while no other of the app's own scenes in front holds the key. Another window of the stage's own scene
/// taking the key, as the system's windows for menus, text input or a sheet do, never takes control away; nor does a
/// scene of the system's in the app, as the keyboard's, whose session has a role of its own. Another of Echo's windows
/// in front with the key, on an iPad showing two, does. Pure.
nonisolated enum StageFocus {
  /// Another scene connected to the app: its session's role, whether it is in front and active, and whether it holds a
  /// key window.
  typealias Scene = (role: String, active: Bool, hasKey: Bool)

  /// Whether the stage's window has the keys.
  ///
  /// - Parameters:
  ///   - windowIsKey: Whether its window is the key window.
  ///   - role: The role of the stage's own scene's session, the app's own.
  ///   - others: The app's other connected scenes.
  /// - Returns: Whether it has them.
  static func has(windowIsKey: Bool, role: String, others: [Scene]) -> Bool {
    windowIsKey || !others.contains { $0.role == role && $0.active && $0.hasKey }
  }
}
