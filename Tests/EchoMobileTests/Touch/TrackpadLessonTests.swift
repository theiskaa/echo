import CoreGraphics
import EchoUI
import Testing

@testable import EchoMobile

struct TrackpadLessonTests {
  // A moment after each step could be seen.
  private let later = TrackpadLesson.seen

  // What the person does on the pad.
  private enum Done {
    case slide(CGFloat, holding: TrackpadLesson.Holding)
    case tap(Int)
    case scroll(CGFloat)
  }

  @Test("each step passes only by its own gesture, in order: move, click, scroll, right-click, drag")
  func stepsInOrder() {
    var lesson = TrackpadLesson(at: .zero)
    let move = TrackpadLesson.moveTravel
    let drag = TrackpadLesson.dragTravel
    let tries: [(PadGesture?, [Done], Done)] = [
      (
        .move, [.tap(1), .slide(move, holding: .primary), .slide(move, holding: .other)],
        .slide(move, holding: .nothing)
      ),
      (.click, [.scroll(TrackpadLesson.scrollTravel), .tap(2)], .tap(1)),
      (.scroll, [.tap(1), .tap(2)], .scroll(TrackpadLesson.scrollTravel)),
      (.rightClick, [.tap(1)], .tap(2)),
      (.drag, [.slide(drag, holding: .nothing), .slide(drag, holding: .other)], .slide(drag, holding: .primary)),
    ]
    var time = Duration.zero
    for (step, wrong, right) in tries {
      time += later
      #expect(lesson.step == step)
      let passedByWrong = wrong.map { done(&lesson, $0, at: time) }
      #expect(passedByWrong.allSatisfy { !$0 })
      let passed = done(&lesson, right, at: time)
      #expect(passed)
    }
    #expect(lesson.isDone)
    let after = done(&lesson, .tap(1), at: time + later)
    #expect(!after)
  }

  @Test("a slide passes the first step only once it has gone far enough in all")
  func moveTravels() {
    var lesson = TrackpadLesson(at: .zero)
    let half = TrackpadLesson.moveTravel / 2
    let first = done(&lesson, .slide(half, holding: .nothing), at: later)
    let second = done(&lesson, .slide(half, holding: .nothing), at: later)
    #expect(!first)
    #expect(second)
  }

  @Test("what is done before a step could be seen doesn't count towards it")
  func unseenDoesntCount() {
    let start = Duration.seconds(10)
    var lesson = TrackpadLesson(at: start)
    let early = done(&lesson, .slide(TrackpadLesson.moveTravel * 2, holding: .nothing), at: start)
    let seen = done(&lesson, .slide(TrackpadLesson.moveTravel, holding: .nothing), at: start + later)
    let tapAtOnce = done(&lesson, .tap(1), at: start + later)
    let tapSeen = done(&lesson, .tap(1), at: start + later * 2)
    #expect([early, seen, tapAtOnce, tapSeen] == [false, true, false, true])
  }

  // Does it on the lesson, which says whether that passed a step.
  private func done(_ lesson: inout TrackpadLesson, _ done: Done, at time: Duration) -> Bool {
    switch done {
    case .slide(let distance, let holding):
      lesson.moved(by: distance, holding: holding, at: time)
    case .tap(let fingers):
      lesson.tapped(fingers: fingers, at: time)
    case .scroll(let distance):
      lesson.scrolled(by: distance, at: time)
    }
  }
}
