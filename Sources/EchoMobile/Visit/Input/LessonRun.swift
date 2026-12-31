import EchoUI
import Observation

/// The trackpad's lesson while it runs on the stage, and how it last ended. When it is practised, and what of the
/// practice reaches the Mac, is the input's (``StageInput``).
@Observable
final class LessonRun {
  /// The lesson; nil while none runs. Unobserved, as it counts a finger's travel on every move: views read ``step``.
  @ObservationIgnored private(set) var lesson: TrackpadLesson? {
    didSet {
      step = lesson?.step
    }
  }
  /// The step under way; nil while none runs. It changes only as a step passes, so a finger on its way to passing one
  /// makes the window again on no frame.
  private(set) var step: PadGesture?
  /// Whether it ran to its end or was skipped since it last began, so it needn't show again.
  private(set) var hasEnded = false
  /// When one was last done or skipped; nil before.
  @ObservationIgnored private(set) var endedAt: Duration?

  /// It begins at its first step, in place of one under way.
  ///
  /// - Parameters:
  ///   - time: When.
  ///   - asked: Whether the person asked for it.
  func begin(at time: Duration, asked: Bool) {
    lesson = TrackpadLesson(at: time, asked: asked)
    hasEnded = false
  }

  /// The rest of it is skipped.
  ///
  /// - Parameter time: When.
  /// - Returns: Whether one ran.
  func skip(at time: Duration) -> Bool {
    guard lesson != nil else {
      return false
    }
    lesson = nil
    ended(at: time)
    return true
  }

  /// It goes without being done, unless the person asked for it.
  ///
  /// - Returns: Whether it went.
  func leave() -> Bool {
    guard lesson?.asked == false else {
      return false
    }
    lesson = nil
    return true
  }

  /// The person did something that may pass its step.
  ///
  /// - Parameters:
  ///   - time: When.
  ///   - done: What they did, which says whether the step passed.
  /// - Returns: Whether the step passed, and whether the lesson is done by it; nil with none under way.
  func practised(
    at time: Duration,
    _ done: (inout TrackpadLesson, Duration) -> Bool
  ) -> (passed: Bool, isDone: Bool)? {
    guard var lesson else {
      return nil
    }
    let passed = done(&lesson, time)
    let isDone = passed && lesson.isDone
    self.lesson = isDone ? nil : lesson
    if isDone {
      ended(at: time)
    }
    return (passed, isDone)
  }

  /// The drag the pad held was cut short with no drop told: a lesson past the drag's start goes back to it.
  ///
  /// - Parameter time: When.
  func dragCut(at time: Duration) {
    _ = lesson?.dropped(byHand: false, at: time)
  }

  /// It came back into sight: its step stands again before what is done counts.
  ///
  /// - Parameter time: When.
  func shown(at time: Duration) {
    lesson?.shown(at: time)
  }

  private func ended(at time: Duration) {
    hasEnded = true
    endedAt = time
  }
}
