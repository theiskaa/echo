import CoreGraphics
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// What the pad does with a stroke the lesson's end, a cancel or a change of the way to point catches half decided:
/// nothing it hadn't decided goes to the Mac.
@MainActor
struct TrackpadLessonEndTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let origin = CGPoint(x: 100, y: 100)

  @Test("a touch on the pad as the lesson is skipped clicks nothing as it lifts within the tap time")
  func skippedMidTouchClicksNothing() {
    let (input, sent) = lesson()
    land(input, at: .zero)
    input.skipLesson()
    _ = input.padLifted(sample(.zero, at: .milliseconds(120)), cancelled: false, in: travel)
    #expect(clicks(sent).isEmpty)
  }

  @Test("the second of two quick taps on Skip, landing on the pad, clicks nothing")
  func secondTapOnSkipClicksNothing() {
    let (input, sent) = lesson()
    input.skipLesson()
    land(input, at: .zero)
    _ = input.padLifted(sample(.zero, at: .milliseconds(60)), cancelled: false, in: travel)
    #expect(clicks(sent).isEmpty)
  }

  @Test("a practised drag the lock holds is dropped as the lesson is skipped, so a finger moves the Mac's pointer")
  func skipDropsTheLockedDrag() {
    let (input, sent) = lesson()
    input.startDrag(in: picture, at: .zero)
    #expect(input.padLocked)
    input.skipLesson()
    #expect(!input.padHolds)
    let before = sent.all.count
    land(input, at: .seconds(1))
    let steps = 1...6
    let slide = steps.map { sample(CGPoint(x: CGFloat($0) * 15, y: 0), at: .milliseconds(1000 + $0 * 16)) }
    _ = input.padMoved(slide, in: travel)
    let since = sent.all.dropFirst(before)
    #expect(since.contains { if case .pointer = $0 { true } else { false } })
    #expect(clicks(sent).isEmpty)
  }

  @Test("a practised drag a finger carries as the lesson is skipped drops at its lift, though the drag lock is on")
  func skipLeavesTheCarriedDrag() {
    let (input, sent) = lesson()
    input.startDrag(in: picture, at: .zero)
    input.fingerLanded(at: .seconds(1))
    input.padLanded(sample(.zero, at: .seconds(1)), stroke: .pointer(Click.primary), locks: true, in: picture)
    input.skipLesson()
    #expect(input.padHolds)
    _ = input.padLifted(sample(.zero, at: .seconds(2)), cancelled: false, in: travel)
    #expect(!input.padHolds)
    #expect(clicks(sent).isEmpty)
  }

  @Test("a real drag held before the lesson began is still held as the lesson is skipped")
  func skipKeepsTheRealDrag() {
    let (input, sent) = trackpad()
    input.startDrag(in: picture, at: .zero)
    input.startLesson()
    input.skipLesson()
    #expect(input.padLocked)
    let clicks = clicks(sent)
    #expect(clicks.map(\.down) == [true])
  }

  @Test("a tap practised before the lesson is skipped arms no drag for the touch after it")
  func skippedPracticeArmsNothing() {
    let clock = ManualClock()
    let (input, sent) = lesson(clock)
    land(input, at: .zero)
    _ = input.padLifted(sample(.zero, at: .milliseconds(60)), cancelled: false, in: travel)
    input.skipLesson()
    clock.advance(by: KeyRowLayout.settle)
    land(input, at: .milliseconds(200))
    let rested = Duration.milliseconds(200) + OneFinger.rest + .milliseconds(10)
    _ = input.padMoved([sample(.zero, at: rested)], in: travel)
    _ = input.padMoved([sample(CGPoint(x: 10, y: 0), at: rested + .milliseconds(16))], in: travel)
    #expect(clicks(sent).isEmpty)
    #expect(!input.padHolds)
  }

  @Test("a touch cancelled after its hold's time, its wake late, presses nothing")
  func lateCancelPressesNothing() {
    let (input, sent) = trackpad()
    land(input, at: .zero)
    let late = OneFinger.holdTime + .milliseconds(10)
    _ = input.padLifted(sample(.zero, at: late), cancelled: true, in: travel)
    #expect(clicks(sent).isEmpty)
    #expect(!input.padHolds)
  }

  @Test("a touch still deciding as fingers turn to Touch is forgotten, and its lift clicks nothing anywhere")
  func turnForgetsTheStroke() {
    let (input, sent) = trackpad()
    land(input, at: .zero)
    input.touchMode = .touch
    #expect(input.padDeadline == nil)
    _ = input.padLifted(sample(.zero, at: .milliseconds(60)), cancelled: false, in: travel)
    #expect(clicks(sent).isEmpty)
  }

  @Test("a drag held as fingers turn to Touch comes up once, at the pointer, before the way changes")
  func turnLetsTheDragUp() {
    let (input, sent) = trackpad()
    land(input, at: .zero)
    _ = input.padLifted(sample(.zero, at: .milliseconds(60)), cancelled: false, in: travel)
    land(input, at: .milliseconds(200))
    let rested = Duration.milliseconds(200) + OneFinger.rest
    _ = input.padWoke(at: rested, in: travel)
    _ = input.padMoved([sample(CGPoint(x: 20, y: 0), at: rested + .milliseconds(16))], in: travel)
    let at = input.pointerPoint(in: picture)
    input.touchMode = .touch
    let all = clicks(sent)
    let ups = all.filter { !$0.down }
    #expect(ups.count == 2)
    #expect(ups.last?.x == Pointer.position(at.x / picture.width))
    #expect(!input.padHolds)
  }

  private var travel: PadTravel {
    PadTravel(picture: picture, display: picture, width: picture.width)
  }

  private func trackpad() -> (StageInput, Recorder<InputMessage>) {
    let (input, sent) = StageInput.controlling(trackpad: true)
    return (input, sent)
  }

  // The trackpad's lesson under way at its first step, seen, so what the pad does is practice.
  private func lesson(_ clock: ManualClock = ManualClock()) -> (StageInput, Recorder<InputMessage>) {
    let (input, sent) = StageInput.controlling(trackpad: true, clock: clock)
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    return (input, sent)
  }

  private func sample(_ moved: CGPoint, at time: Duration) -> FingerSample {
    FingerSample(point: CGPoint(x: origin.x + moved.x, y: origin.y + moved.y), time: time)
  }

  private func land(_ input: StageInput, at time: Duration) {
    input.fingerLanded(at: time)
    input.padLanded(sample(.zero, at: time), stroke: .pointer(Click.primary), in: picture)
  }

  private func clicks(_ sent: Recorder<InputMessage>) -> [Click] {
    sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
  }
}
