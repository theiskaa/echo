/// When the trackpad's lesson begins by itself: the first time the trackpad takes fingers on this device, or, after a
/// key or a click, as a finger next uses it, and again once the person asks for it.
struct LessonStart {
  let pane: StagePane
  let preferences: MobilePreferences
  // Whether it was wanted as last looked at, so its note shows as it comes and not at each step.
  private var wasWanted = false

  /// Creates it, with no lesson wanted yet.
  ///
  /// - Parameters:
  ///   - pane: Where the lesson is practised.
  ///   - preferences: Whether it was done on this device.
  init(pane: StagePane, preferences: MobilePreferences) {
    self.pane = pane
    self.preferences = preferences
  }

  /// Whether the lesson belongs on a trackpad that takes fingers now: one under way, or one still to be done. It is
  /// for fingers, so after a key or a click none begins until a finger uses the trackpad.
  var isWanted: Bool {
    let input = pane.input
    return input.padIsLive && !preferences.trackpadLessonDone
      && (input.lessonStep != nil || input.lastInput != .keyOrClick)
  }

  /// The lesson begins, or goes on, as it comes to be wanted, under the note that says it is only practice.
  mutating func settle() {
    let wanted = isWanted
    defer { wasWanted = wanted }
    guard wanted, !wasWanted else {
      return
    }
    pane.input.startLesson()
    pane.showNote()
  }
}
