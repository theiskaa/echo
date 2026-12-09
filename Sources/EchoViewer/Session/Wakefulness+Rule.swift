extension Wakefulness {
  /// What a session keeps awake while it shows a Mac.
  public enum Rule: Equatable, Sendable {
    /// A Mac's: it stays awake for the whole session and holds its display while the picture can be seen, through
    /// the system's activities.
    case mac
    /// A screen with an idle timer of its own: no activity is held, and the session says the screen should stay awake
    /// only while the picture can be seen and a frame came within `quietAfter`, so a still picture lets it sleep as
    /// the person's own input would not.
    case screen(quietAfter: Duration)

    /// Whether the screen should stay awake now.
    ///
    /// - Parameters:
    ///   - pictureVisible: Whether the picture can be seen.
    ///   - sinceFrame: How long since the last frame came; nil when none has.
    /// - Returns: Whether to keep the screen awake: under the Mac's rule never, as its activities do that.
    func screenAwake(pictureVisible: Bool, sinceFrame: Duration?) -> Bool {
      switch self {
      case .mac:
        false
      case .screen(let quietAfter):
        pictureVisible && sinceFrame.map { $0 <= quietAfter } == true
      }
    }
  }
}
