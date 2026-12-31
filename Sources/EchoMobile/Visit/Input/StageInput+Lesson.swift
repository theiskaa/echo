import CoreGraphics
import EchoUI
import EchoWire

/// The trackpad's lesson, which fingers practise on the pad: what they do then stays here (``PracticeGate``).
extension StageInput {
  /// The trackpad's lesson while it runs; nil otherwise. Its steps pass only while the room is a trackpad, where it
  /// shows.
  var lesson: TrackpadLesson? {
    lessonRun.lesson
  }

  /// The step of the trackpad's lesson under way; nil while none runs.
  var lessonStep: PadGesture? {
    lessonRun.step
  }

  /// Whether the lesson ran to its end or was skipped since it last began, so it needn't show again.
  var lessonEnded: Bool {
    lessonRun.hasEnded
  }

  /// Whether the lesson stands on the trackpad, to be practised whenever that takes fingers.
  var lessonStands: Bool {
    lessonStep != nil && roomIsTrackpad
  }

  /// Whether the lesson is practised now: while it runs and the trackpad takes fingers, where it shows.
  var practising: Bool {
    controlling && lessonStands
  }

  /// The trackpad's lesson begins by itself at its first step, unless one runs already.
  func startLesson() {
    if lesson == nil {
      lessonRun.begin(at: elapsed(), asked: false)
    }
  }

  /// The trackpad's lesson from its first step, from Play the Trackpad Lesson: one under way starts over, and with none
  /// one begins, whatever the person last used, which shows as the trackpad next takes fingers.
  func lessonAgain() {
    lessonRun.begin(at: elapsed(), asked: true)
  }

  /// The rest of the trackpad's lesson is skipped.
  func skipLesson() {
    if lessonRun.skip(at: elapsed()) {
      practiceEnded()
    }
  }

  /// A trackpad or a mouse clicked: a lesson that began by itself goes, as it is for fingers, and isn't done, so it
  /// begins again as a finger next uses the trackpad. One the person asked for stays.
  func leaveLesson() {
    if lessonRun.leave() {
      practiceEnded()
    }
  }

  /// Whether what `input` does now is the lesson's practice, which stays here: a finger's or the Pencil's, never a
  /// trackpad's or a mouse's, whose pointer always reaches the Mac.
  ///
  /// - Parameter input: What does it.
  /// - Returns: Whether it is practice.
  func practises(_ input: LastInput) -> Bool {
    practising && input == .touch
  }

  // Fingers' scroll began: whether it is practice, which leaves the keys row as it is to its end, as the rest of it
  // and its coast are.
  func practisesScroll() -> Bool {
    practice.scrollBegan(practising: practising)
    return practising
  }

  // Whether the scroll gesture under way began as practice.
  var scrollIsPractice: Bool {
    practice.scrollsAsPractice
  }

  // The person did something on the trackpad, which may pass the lesson's step; only while it shows.
  func practised(_ done: (inout TrackpadLesson, Duration) -> Bool) {
    guard practising, let step = lessonRun.practised(at: elapsed(), done), step.passed else {
      return
    }
    haptics.feel(.lessonStep)
    if step.isDone {
      practiceEnded()
    }
  }

  /// The drag the pad held was cut short with no drop told: a lesson past the drag's start goes back to it.
  func lessonDragCut() {
    lessonRun.dragCut(at: elapsed())
  }

  // A picture one point each way, in which a place on it is its own share of the display.
  private static let unit = CGSize(width: 1, height: 1)

  // No lesson runs any more: a drag it practised that no finger carries is dropped, as the Mac never had it, no press
  // or tap it practised counts with the next click or arms the next drag, and where practice moved the pointer, which
  // never moved the Mac's, the Mac's goes where it is drawn; a practised press still held sends it there as it comes
  // up.
  private func practiceEnded() {
    if practice.holds, padDrag.press == nil, padDrag.letGo() {
      holdLifted(Click.primary, in: Self.unit, felt: false)
    }
    pointer.startOver()
    padDrag.disarm()
    if practice.pointerToTell() {
      send(pointer.move(to: touch.cursor.place, in: Self.unit))
    }
  }
}
