#if DEBUG
  /// An ask from outside the window to show one Mac. It names the Mac and nothing else: where the Mac is reached and
  /// the key it must show are the window's own to say.
  nonisolated enum GlanceAsk: Equatable, Sendable {
    /// The paired Mac with this ``ListedMac/choiceID``.
    case mac(choiceID: String)
    /// The Mac opened last.
    case recent
  }
#endif
