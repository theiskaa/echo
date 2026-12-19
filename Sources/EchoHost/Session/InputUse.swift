/// What the viewer may do on this Mac, each read from the one ``InputGate``: which of them go in which
/// ``InputPhase``, as a table.
enum InputUse: Sendable, CaseIterable {
  /// Keys and clicks, and what follows them back: the focus, the pointer's shape and actions refused.
  case keys
  /// Something here offered the viewer afresh: a drag out of the picture, or what was copied, read as it goes.
  case offers
  /// A fetch of what stands offered.
  case fetches
  /// Files the viewer drops or pastes, offered afresh, a drop queued on the viewer while the session replaced let go
  /// among them.
  case drops
  /// A transfer already under way going on.
  case sends
  /// A transfer the link cut taken up again.
  case resumes
  /// What the viewer pasted put on the clipboard.
  case pastes
  /// A drop posted where the viewer let it go: one that arrives while the session replaced still lets go waits for
  /// it, as ``InputGate/released()`` does, rather than giving up.
  case placing

  /// Whether it goes in a phase, before the viewer's control and the lock are asked.
  ///
  /// - Parameter phase: The phase.
  /// - Returns: Whether it does.
  func goes(in phase: InputPhase) -> Bool {
    switch (self, phase) {
    case (_, .withdrawn): false
    case (.sends, _): true
    case (.drops, .waiting), (.resumes, .waiting): true
    case (_, .open): true
    case (_, .waiting), (_, .closed): false
    }
  }
}
