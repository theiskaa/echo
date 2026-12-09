/// What a viewer keeps awake while it shows a Mac.
public enum AwakeRule: Equatable, Sendable {
  /// Through the system's activities, as a Mac does: this device stays awake for the whole session, so it lasts while
  /// the window is hidden, and its display while the picture can be seen, as a person watching may not touch it.
  case activities
  /// By the screen's own idle timer: no activity is held, and the session says the screen should stay lit while the
  /// picture can be seen and a frame came within `quietAfter`. A picture that stays still that long lets the screen
  /// sleep, as it would for a person who stopped touching it.
  case screen(quietAfter: Duration)

  /// Whether the session notes when each frame comes and judges the screen by it: only under the screen's rule.
  var watchesFrames: Bool {
    switch self {
    case .activities:
      false
    case .screen:
      true
    }
  }

  /// Whether the screen should stay lit now.
  ///
  /// - Parameters:
  ///   - pictureVisible: Whether the picture can be seen.
  ///   - sinceFrame: How long since the last frame came; nil when none has.
  /// - Returns: Whether to keep the screen lit: under the activities never, as they keep the display awake instead.
  func screenAwake(pictureVisible: Bool, sinceFrame: Duration?) -> Bool {
    switch self {
    case .activities:
      false
    case .screen(let quietAfter):
      pictureVisible && sinceFrame.map { $0 <= quietAfter } == true
    }
  }
}
