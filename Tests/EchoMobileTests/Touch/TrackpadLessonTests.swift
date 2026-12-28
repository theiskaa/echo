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
    case tap(TrackpadLesson.Tap)
    case scroll(CGFloat)
    case drop(byHand: Bool)
  }

  @Test("each step passes only by its own gesture, in order: move, click, scroll, right-click, drag, regrip, drop")
  func stepsInOrder() {
    var lesson = TrackpadLesson(at: .zero)
    let move = TrackpadLesson.moveTravel
    let drag = TrackpadLesson.dragTravel
    let regrip = TrackpadLesson.regripTravel
    let tries: [(PadGesture?, [Done], Done)] = [
      (
        .move, [.tap(.one), .slide(move, holding: .press), .slide(move, holding: .other)],
        .slide(move, holding: .nothing)
      ),
      (.click, [.scroll(TrackpadLesson.scrollTravel), .tap(.two)], .tap(.one)),
      (.scroll, [.tap(.one), .tap(.two)], .scroll(TrackpadLesson.scrollTravel)),
      (.rightClick, [.tap(.one)], .tap(.two)),
      (
        .drag, [.slide(drag, holding: .nothing), .slide(drag, holding: .other), .slide(drag, holding: .press)],
        .slide(drag, holding: .drag)
      ),
      (.regrip, [.slide(regrip, holding: .drag), .tap(.one)], .slide(regrip, holding: .regrip)),
      (.drop, [.tap(.one), .slide(regrip, holding: .regrip)], .drop(byHand: true)),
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
    let after = done(&lesson, .tap(.one), at: time + later)
    #expect(!after)
  }

  @Test("a drag's regrip and drop count at once, as they follow the drag the lesson saw")
  func regripAndDropAtOnce() {
    var lesson = dragStarted(at: .seconds(10))
    let regripped = done(&lesson, .slide(TrackpadLesson.regripTravel, holding: .regrip), at: .seconds(10))
    let dropped = done(&lesson, .drop(byHand: true), at: .seconds(10))
    #expect(regripped)
    #expect(dropped)
    #expect(lesson.isDone)
  }

  @Test("a drag dropped before a finger came back to it is a whole drag, and ends the lesson")
  func dropWithoutRegrip() {
    var lesson = dragStarted(at: .seconds(10))
    let dropped = done(&lesson, .drop(byHand: true), at: .seconds(11))
    #expect(dropped)
    #expect(lesson.isDone)
  }

  @Test("a drag cut short before its drop goes back to its start")
  func dragCutShort() {
    var cut = dragStarted(at: .seconds(10))
    _ = done(&cut, .slide(TrackpadLesson.regripTravel, holding: .regrip), at: .seconds(10))
    let cancelled = done(&cut, .drop(byHand: false), at: .seconds(11))
    #expect(!cancelled)
    #expect(cut.step == .drag)
    let again = done(&cut, .slide(TrackpadLesson.dragTravel, holding: .drag), at: .seconds(11))
    let seen = done(&cut, .slide(TrackpadLesson.dragTravel, holding: .drag), at: .seconds(11) + later)
    #expect([again, seen] == [false, true])
  }

  @Test("two drags, each too short, don't pass the drag's step together", arguments: [true, false])
  func shortDrags(byHand: Bool) {
    var lesson = dragStarted(at: .seconds(10))
    _ = done(&lesson, .drop(byHand: false), at: .seconds(11))
    let short = TrackpadLesson.dragTravel * 2 / 3
    let first = done(&lesson, .slide(short, holding: .drag), at: .seconds(11) + later)
    let dropped = done(&lesson, .drop(byHand: byHand), at: .seconds(11) + later)
    let second = done(&lesson, .slide(short, holding: .drag), at: .seconds(12) + later)
    #expect([first, dropped, second] == [false, false, false])
    #expect(lesson.step == .drag)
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
    let tapAtOnce = done(&lesson, .tap(.one), at: start + later)
    let tapSeen = done(&lesson, .tap(.one), at: start + later * 2)
    #expect([early, seen, tapAtOnce, tapSeen] == [false, true, false, true])
  }

  @Test("a tap in the pad's corner passes the right click's step as itself, and never the click's")
  func cornerTap() {
    var lesson = TrackpadLesson(at: .zero)
    var time = later
    _ = done(&lesson, .slide(TrackpadLesson.moveTravel, holding: .nothing), at: time)
    time += later
    let cornerClicks = done(&lesson, .tap(.corner), at: time)
    _ = done(&lesson, .tap(.one), at: time)
    time += later
    _ = done(&lesson, .scroll(TrackpadLesson.scrollTravel), at: time)
    time += later
    let cornerRightClicks = done(&lesson, .tap(.corner), at: time)
    #expect(!cornerClicks)
    #expect(cornerRightClicks)
    #expect(lesson.step == .drag)
  }

  // Does it on the lesson, which says whether that passed a step.
  private func done(_ lesson: inout TrackpadLesson, _ done: Done, at time: Duration) -> Bool {
    switch done {
    case .slide(let distance, let holding):
      lesson.moved(by: distance, holding: holding, at: time)
    case .tap(let tap):
      lesson.tapped(tap, at: time)
    case .scroll(let distance):
      lesson.scrolled(by: distance, at: time)
    case .drop(let byHand):
      lesson.dropped(byHand: byHand, at: time)
    }
  }

  // A lesson at its regrip's step, its drag started at `time`.
  private func dragStarted(at time: Duration) -> TrackpadLesson {
    var lesson = TrackpadLesson(at: .zero)
    var now = Duration.zero
    let steps: [Done] = [
      .slide(TrackpadLesson.moveTravel, holding: .nothing), .tap(.one), .scroll(TrackpadLesson.scrollTravel),
      .tap(.two),
    ]
    for step in steps {
      now += later
      _ = done(&lesson, step, at: now)
    }
    _ = done(&lesson, .slide(TrackpadLesson.dragTravel, holding: .drag), at: max(now + later, time))
    return lesson
  }
}
