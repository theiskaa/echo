/// Whether the stage's window has the keys and the person's fingers, so input may go to the Mac: while it is the key
/// window, or while no other of the app's own scenes in front holds the key. Another window of the stage's own scene
/// taking the key, as the system's windows for menus, text input or a sheet do, never takes control away; nor does a
/// scene of the system's in the app, as the keyboard's, whose session has a role of its own. Another of Echo's windows
/// in front with the key, on an iPad showing two, does. Pure. Whether the stage is in front is narrower: its own window
/// is the key window, and its scene looks frontmost, which another app beside it in Stage Manager or on a display
/// takes away though the scene stays active.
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

  /// Whether the stage is in front: its window is the key window, in a scene that looks frontmost.
  ///
  /// - Parameters:
  ///   - windowIsKey: Whether its window is the key window.
  ///   - frontmost: Whether its scene looks frontmost: not while another app beside it is in front.
  /// - Returns: Whether it is.
  static func inFront(windowIsKey: Bool, frontmost: Bool) -> Bool {
    windowIsKey && frontmost
  }
}
