import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

/// The pad's drags, from the finger's own samples down to what goes to the Mac: a tap, a pause and a move, its grace
/// and regrip, the single hold, the lock, and every way a press is let go.
@MainActor
struct TrackpadDragTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let origin = CGPoint(x: 100, y: 100)
  private let rests = Duration.milliseconds(200) + OneFinger.rest

  @Test("a tap, a pause and a move press once, counted one, where the pointer rested, and move with it held")
  func tapPauseMoveDrags() {
    let (input, sent) = trackpad()
    tap(input, landing: .zero, lifting: .milliseconds(60))
    land(input, at: .milliseconds(200))
    let resting = input.pointerPoint(in: picture)
    _ = input.padWoke(at: rests, in: travel)
    _ = input.padMoved([sample(CGPoint(x: 20, y: 0), at: rests + .milliseconds(16))], in: travel)
    let downs = downs(sent)
    #expect(downs.map(\.count) == [1, 1])
    #expect(downs.last?.x == Pointer.position(resting.x / picture.width))
    #expect(input.padHolds)
    let last = moves(sent).last
    #expect(last?.buttons == [.left])
  }

  @Test("a pause then a still lift within the tap time is a double click, and after it nothing")
  func pauseThenLift() {
    let (input, sent) = trackpad()
    tap(input, landing: .zero, lifting: .milliseconds(60))
    land(input, at: .milliseconds(80))
    _ = input.padWoke(at: .milliseconds(80) + OneFinger.rest, in: travel)
    _ = input.padLifted(sample(.zero, at: .milliseconds(320)), cancelled: false, in: travel)
    #expect(clicks(sent, \.count) == [1, 1, 2, 2])
    let (late, lateSent) = trackpad()
    tap(late, landing: .zero, lifting: .milliseconds(60))
    land(late, at: .milliseconds(200))
    _ = late.padWoke(at: rests, in: travel)
    _ = late.padLifted(sample(.zero, at: .milliseconds(600)), cancelled: false, in: travel)
    #expect(clicks(lateSent).count == 2)
    #expect(!late.padHolds)
  }

  @Test("a corner tap, a placement or two fingers' tap arm nothing")
  func othersArmNothing() {
    let (corner, cornerSent) = trackpad()
    land(corner, at: .zero, stroke: .pointer(Click.secondary))
    _ = corner.padLifted(sample(.zero, at: .milliseconds(60)), cancelled: false, in: travel)
    restAndMove(corner)
    #expect(!corner.padHolds)
    #expect(downs(cornerSent).count == 1)
    let (placed, _) = trackpad()
    tap(placed, landing: .zero, lifting: .milliseconds(60))
    placed.pointerPlaced(at: CGPoint(x: 500, y: 250), in: picture)
    restAndMove(placed)
    #expect(!placed.padHolds)
    let (two, _) = trackpad()
    two.tap(Click.secondary, at: origin, in: picture, time: .milliseconds(60))
    restAndMove(two)
    #expect(!two.padHolds)
  }

  @Test("Start Drag that only picks an app in the Mac's switcher leaves the next press its release")
  func switcherPickLeavesTheNextPress() {
    let (input, sent) = trackpad()
    input.row(.press(.switchApps), at: .zero)
    #expect(input.startDrag(in: picture, at: .zero) == nil)
    let before = clicks(sent).count
    input.press(Click.primary, at: origin, in: picture, time: .seconds(1), by: .keyOrClick, reach: 0)
    #expect(input.release(Click.primary, at: origin, in: picture))
    let downs = clicks(sent, \.down)
    #expect(downs[before...] == [true, false])
  }

  @Test("a tap that picks an app in the Mac's switcher arms nothing")
  func switcherPickArmsNothing() {
    let (input, sent) = trackpad()
    input.row(.press(.switchApps), at: .zero)
    tap(input, landing: .zero, lifting: .milliseconds(60))
    restAndMove(input)
    #expect(!input.keys.isSwitching)
    #expect(!input.padHolds)
    #expect(downs(sent).isEmpty)
  }

  @Test("a finger back within the grace carries the drag on with no second press, and a still tap there drops it")
  func regrip() {
    let (input, sent) = trackpad()
    drag(input)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    #expect(input.padHolds)
    land(input, at: .milliseconds(600))
    _ = input.padMoved([sample(CGPoint(x: 30, y: 0), at: .milliseconds(700))], in: travel)
    _ = input.padLifted(sample(CGPoint(x: 30, y: 0), at: .milliseconds(720)), cancelled: false, in: travel)
    land(input, at: .milliseconds(800))
    let dropped = input.padLifted(sample(.zero, at: .milliseconds(860)), cancelled: false, in: travel)
    let presses = clicks(sent)
    #expect(presses.map(\.down) == [true, false, true, false])
    #expect(dropped.contains(.released))
    #expect(!input.padHolds)
    #expect(input.padDeadline == nil)
  }

  @Test("a drag left alone drops once at the grace's end, and a still touch that came back drops once too")
  func graceEnds() {
    let (input, sent) = trackpad()
    drag(input)
    let lift = Duration.milliseconds(500)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: lift), cancelled: false, in: travel)
    #expect(input.padDeadline == lift + PadDrag.grace)
    _ = input.padWoke(at: lift + PadDrag.grace, in: travel)
    _ = input.padWoke(at: lift + PadDrag.grace + .milliseconds(10), in: travel)
    #expect(ups(sent).count == 2)
    let (back, backSent) = trackpad()
    drag(back)
    _ = back.padLifted(sample(CGPoint(x: 20, y: 0), at: lift), cancelled: false, in: travel)
    land(back, at: lift + .milliseconds(300))
    let ends = lift + .milliseconds(300) + OneFinger.tapTime
    _ = back.padWoke(at: ends, in: travel)
    _ = back.padLifted(sample(.zero, at: ends + .milliseconds(100)), cancelled: false, in: travel)
    #expect(ups(backSent).count == 2)
    #expect(!back.padHolds)
  }

  @Test("the single hold lets go at once on its lift, still or moved")
  func singleHold() {
    for moves in [false, true] {
      let (input, sent) = trackpad()
      land(input, at: .zero)
      _ = input.padWoke(at: OneFinger.holdTime, in: travel)
      let to = CGPoint(x: moves ? 30 : 0, y: 0)
      if moves {
        _ = input.padMoved([sample(to, at: OneFinger.holdTime + .milliseconds(30))], in: travel)
      }
      _ = input.padLifted(sample(to, at: OneFinger.holdTime + .milliseconds(60)), cancelled: false, in: travel)
      #expect(clicks(sent, \.down) == [true, false])
      #expect(input.padDeadline == nil)
    }
  }

  @Test("with the lock on a moved drag holds until a tap, and a still press never locks")
  func lock() {
    let (input, sent) = trackpad()
    drag(input, locks: true)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    #expect(input.padDeadline == nil)
    land(input, at: .seconds(5), locks: true)
    _ = input.padLifted(sample(.zero, at: .seconds(5) + .milliseconds(60)), cancelled: false, in: travel)
    #expect(clicks(sent, \.down) == [true, false, true, false])
    let (still, stillSent) = trackpad()
    land(still, at: .zero, locks: true)
    _ = still.padWoke(at: OneFinger.holdTime, in: travel)
    _ = still.padLifted(sample(.zero, at: OneFinger.holdTime + .milliseconds(60)), cancelled: false, in: travel)
    #expect(clicks(stillSent, \.down) == [true, false])
  }

  @Test("a second finger during a drag lets its button up first, and the fingers hold off until all lift")
  func secondFingerReleases() {
    let (input, sent) = trackpad()
    drag(input)
    let joined = input.padJoined(in: travel, at: .milliseconds(500))
    #expect(joined.contains(.released))
    #expect(joined.last == .holdOff)
    #expect(clicks(sent, \.down) == [true, false, true, false])
    #expect(!input.padHolds)
  }

  @Test("every let go lets the drag's button up once, forgets the armed tap, and leaves no wake")
  func letGoes() {
    let ways: [(StageInput) -> Void] = [
      { $0.letGo() },
      { $0.leaveFront(in: CGSize(width: 1000, height: 500)) },
      { $0.displaySwitched() },
      { $0.viewMoved(in: CGSize(width: 1000, height: 500)) },
    ]
    for way in ways {
      let (input, sent) = trackpad()
      drag(input)
      _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
      way(input)
      #expect(!input.padHolds)
      #expect(input.padDeadline == nil)
      land(input, at: .milliseconds(600))
      _ = input.padWoke(at: .seconds(1), in: travel)
      let ups = ups(sent)
      #expect(ups.count <= 2)
    }
  }

  @Test(
    "a hold that picked an app, then a display switch and a cancelled touch, leaves the next hold's button free to come up"
  )
  func pickThenSwitchFreesTheButton() {
    let (input, sent) = trackpad()
    input.row(.press(.switchApps), at: .zero)
    land(input, at: .zero)
    _ = input.padWoke(at: OneFinger.holdTime, in: travel)
    input.displaySwitched()
    _ = input.padLifted(sample(.zero, at: .seconds(1)), cancelled: true, in: travel)
    land(input, at: .seconds(2))
    _ = input.padWoke(at: .seconds(2) + OneFinger.holdTime, in: travel)
    _ = input.padLifted(sample(.zero, at: .seconds(3)), cancelled: false, in: travel)
    #expect(clicks(sent, \.down) == [true, false])
  }

  @Test("a mouse pressing during a drag's grace takes the button over: the drag's comes up first, and no wake drops it")
  func mouseTakesTheButtonOver() {
    let (input, sent) = trackpad()
    drag(input)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    input.press(Click.primary, at: origin, in: picture, time: .milliseconds(600), by: .keyOrClick, reach: 4)
    #expect(!input.padHolds)
    #expect(input.padDeadline == nil)
    _ = input.padWoke(at: .seconds(1), in: travel)
    #expect(clicks(sent, \.down) == [true, false, true, false, true])
  }

  @Test("a slide's lift lets up no button it never pressed, as a mouse's held one")
  func slideReleasesNothing() {
    let (input, sent) = trackpad()
    input.press(Click.primary, at: origin, in: picture, time: .zero, by: .keyOrClick, reach: 4)
    land(input, at: .seconds(1))
    _ = input.padMoved([sample(CGPoint(x: 30, y: 0), at: .seconds(1) + .milliseconds(30))], in: travel)
    let end = sample(CGPoint(x: 30, y: 0), at: .seconds(1) + .milliseconds(60))
    let lifted = input.padLifted(end, cancelled: false, in: travel)
    #expect(!lifted.contains(.released))
    #expect(clicks(sent, \.down) == [true])
  }

  @Test("the corner carries a held drag on as the pad does: its hold presses nothing again")
  func cornerRegrips() {
    let (input, sent) = trackpad()
    drag(input, locks: true)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    land(input, at: .seconds(1), stroke: .pointer(Click.secondary), locks: true)
    _ = input.padWoke(at: .seconds(1) + OneFinger.holdTime, in: travel)
    #expect(downs(sent).count == 2)
    #expect(input.padHolds)
  }

  @Test("a key typed between a tap and the next touch disarms the drag")
  func keyDisarms() {
    let (input, sent) = trackpad()
    tap(input, landing: .zero, lifting: .milliseconds(60))
    input.keys.typeKey(KeyCode.escape)
    restAndMove(input)
    #expect(sent.all.contains { if case .key = $0 { true } else { false } })
    #expect(!input.padHolds)
    #expect(downs(sent).count == 1)
  }

  @Test("a let go while a returning finger previews a move leaves the drawn pointer where the button came up")
  func letGoDuringPreviewStaysInStep() {
    let (input, sent) = trackpad()
    drag(input)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    land(input, at: .milliseconds(600))
    _ = input.padMoved([sample(CGPoint(x: 3, y: 0), at: .milliseconds(616))], in: travel)
    input.leaveFront(in: picture)
    let up = ups(sent).last
    #expect(up?.x == Pointer.position(input.pointerPoint(in: picture).x / picture.width))
  }

  @Test("a display switched to with a drag held leaves the Mac to be told the pointer again")
  func displaySwitchForgetsThePointer() {
    let (input, _) = trackpad()
    drag(input)
    input.displaySwitched()
    #expect(!input.touch.pointerTold)
  }

  @Test("a sample later than a decision's time is decided after it, though the wake never came")
  func lateSamplesWaitForTheDecision() {
    let (input, sent) = trackpad()
    tap(input, landing: .zero, lifting: .milliseconds(60))
    land(input, at: .milliseconds(200))
    _ = input.padMoved([sample(CGPoint(x: 20, y: 0), at: rests + .milliseconds(10))], in: travel)
    #expect(input.padHolds)
    let lift = Duration.milliseconds(500)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: lift), cancelled: false, in: travel)
    land(input, at: lift + PadDrag.grace + .milliseconds(10))
    #expect(!input.padHolds)
    #expect(clicks(sent, \.down) == [true, false, true, false])
  }

  @Test("a grab is felt once at the real press, a drop the person made once, and a cut or a pause nothing")
  func feelsOnlyWhatHappened() {
    let heard = HapticsHeard()
    let (input, _) = trackpad(heard: heard)
    tap(input, landing: .zero, lifting: .milliseconds(60))
    land(input, at: .milliseconds(200))
    _ = input.padWoke(at: rests, in: travel)
    let paused = heard.played
    _ = input.padMoved([sample(CGPoint(x: 20, y: 0), at: rests + .milliseconds(16))], in: travel)
    _ = input.padMoved([sample(CGPoint(x: 40, y: 0), at: rests + .milliseconds(32))], in: travel)
    _ = input.padLifted(sample(CGPoint(x: 40, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    let lifted = heard.played
    _ = input.padWoke(at: .milliseconds(500) + PadDrag.grace, in: travel)
    #expect(paused == [.light])
    #expect(lifted == [.light, .rigid])
    #expect(heard.played == [.light, .rigid, .soft])
    let cutHeard = HapticsHeard()
    let (cut, _) = trackpad(heard: cutHeard)
    drag(cut)
    _ = cut.padJoined(in: travel, at: .milliseconds(500))
    let cancelledHeard = HapticsHeard()
    let (cancelled, _) = trackpad(heard: cancelledHeard)
    drag(cancelled)
    _ = cancelled.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: true, in: travel)
    #expect(cutHeard.played == [.light, .rigid])
    #expect(cancelledHeard.played == [.light, .rigid])
  }

  @Test("a tap that drops is felt as a drop, not a click, and a let go of control is felt as nothing")
  func tapDropFeelsADrop() {
    let heard = HapticsHeard()
    let (input, _) = trackpad(heard: heard)
    drag(input)
    _ = input.padLifted(sample(CGPoint(x: 20, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    land(input, at: .milliseconds(600))
    _ = input.padLifted(sample(.zero, at: .milliseconds(660)), cancelled: false, in: travel)
    #expect(heard.played == [.light, .rigid, .soft])
    let lostHeard = HapticsHeard()
    let (lost, _) = trackpad(heard: lostHeard)
    drag(lost)
    lost.letGo()
    #expect(lostHeard.played == [.light, .rigid])
  }

  @Test("a hold that only picks an app in the Mac's switcher, and a tap the display fence holds back, feel nothing")
  func nothingFeltForWhatNeverWent() {
    let heard = HapticsHeard()
    // Heard only from after the switcher's press.
    var hearing = false
    let (input, _) = StageInput.controlling(trackpad: true, haptics: heard.player) { hearing }
    input.row(.press(.switchApps), at: .zero)
    hearing = true
    land(input, at: .zero)
    _ = input.padWoke(at: OneFinger.holdTime, in: travel)
    let fencedHeard = HapticsHeard()
    let (fenced, sent) = trackpad(heard: fencedHeard)
    fenced.awaitDisplay()
    tap(fenced, landing: .zero, lifting: .milliseconds(60))
    #expect(!heard.played.contains(.rigid))
    #expect(fencedHeard.played.isEmpty)
    #expect(downs(sent).isEmpty)
  }

  @Test("VoiceOver's Start Drag presses at the pointer and the lock holds it, which Drop or a tap lets go")
  func startDragAndDrop() {
    let (input, sent) = trackpad()
    let at = input.startDrag(in: picture, at: .zero)
    #expect(at == input.pointerPoint(in: picture))
    #expect(input.padHolds)
    #expect(input.padLocked)
    #expect(input.startDrag(in: picture, at: .zero) == nil)
    #expect(input.dropDrag(in: picture, at: .seconds(1)))
    #expect(!input.padLocked)
    #expect(!input.dropDrag(in: picture, at: .seconds(1)))
    input.startDrag(in: picture, at: .seconds(2))
    tap(input, landing: .seconds(3), lifting: .seconds(3) + .milliseconds(60))
    #expect(clicks(sent, \.down) == [true, false, true, false])
    #expect(!input.padHolds)
  }

  @Test("the stage is told each time what the pad shows of its button changes, and never while it stays")
  func stageHearsTheButton() {
    let (input, _) = trackpad()
    let owner = Recorder<PadDrag.Shown>()
    input.follow(for: owner, StageFollower(padHeld: { [weak input] in owner.record(input?.padDrag.shown ?? .free) }))
    drag(input)
    _ = input.padMoved([sample(CGPoint(x: 40, y: 0), at: rests + .milliseconds(32))], in: travel)
    let lift = Duration.milliseconds(500)
    _ = input.padLifted(sample(CGPoint(x: 40, y: 0), at: lift), cancelled: false, in: travel)
    land(input, at: lift + .milliseconds(100))
    input.letGo()
    #expect(owner.all == [.carried, .grace(ends: lift + PadDrag.grace), .carried, .free])
  }

  @Test("the lesson's whole drag passes by a tap, a pause and a move, a regrip and a tap that drops, all kept here")
  func lessonTeachesTheWholeDrag() {
    let clock = ManualClock()
    let (input, sent) = lessonAtDrag(clock)
    drag(input, by: 80)
    #expect(input.lesson?.step == .regrip)
    _ = input.padLifted(sample(CGPoint(x: 80, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    land(input, at: .milliseconds(600))
    let steps = 1...6
    let regrip = steps.map { sample(CGPoint(x: CGFloat($0) * 15, y: 0), at: .milliseconds(600 + $0 * 16)) }
    _ = input.padMoved(regrip, in: travel)
    #expect(input.lesson?.step == .drop)
    _ = input.padLifted(sample(CGPoint(x: 90, y: 0), at: .milliseconds(720)), cancelled: false, in: travel)
    land(input, at: .milliseconds(800))
    _ = input.padLifted(sample(.zero, at: .milliseconds(860)), cancelled: false, in: travel)
    #expect(input.lesson == nil)
    #expect(input.lessonEnded)
    #expect(clicks(sent).isEmpty)
    #expect(moves(sent).count == 1)
    #expect(moves(sent).last?.buttons == [])
  }

  @Test("a finger back too late, just after the lesson's drag dropped, presses nothing; one landing later does")
  func lateRegripPressesNothing() {
    let clock = ManualClock()
    let (input, sent) = lessonAtDrag(clock)
    drag(input, by: 80)
    _ = input.padLifted(sample(CGPoint(x: 80, y: 0), at: .milliseconds(500)), cancelled: false, in: travel)
    _ = input.padWoke(at: .milliseconds(500) + PadDrag.grace, in: travel)
    clock.advance(by: KeyRowLayout.settle / 2)
    land(input, at: .seconds(1))
    _ = input.padWoke(at: .seconds(1) + OneFinger.holdTime, in: travel)
    _ = input.padLifted(sample(.zero, at: .seconds(2)), cancelled: false, in: travel)
    #expect(clicks(sent).isEmpty)
    clock.advance(by: KeyRowLayout.settle)
    land(input, at: .seconds(3))
    _ = input.padWoke(at: .seconds(3) + OneFinger.holdTime, in: travel)
    #expect(downs(sent).count == 1)
  }

  @Test("the lesson's drag cut short, by another finger, a let go or a mouse's press, goes back to its start")
  func lessonDragCutShort() {
    let cuts: [(StageInput) -> Void] = [
      { _ = $0.padJoined(in: travel, at: .seconds(1)) },
      { $0.letGo() },
      { $0.press(Click.primary, at: origin, in: picture, time: .seconds(1), by: .keyOrClick, reach: .zero) },
    ]
    for cut in cuts {
      let (input, _) = lessonAtDrag(ManualClock())
      drag(input, by: 80)
      #expect(input.lesson?.step == .regrip)
      cut(input)
      #expect(input.lesson?.step == .drag)
    }
  }

  private var travel: PadTravel {
    PadTravel(picture: picture, display: picture, width: picture.width)
  }

  // Input controlling Studio in Trackpad mode, whose haptics play to `heard` where one is given.
  private func trackpad(heard: HapticsHeard? = nil) -> (StageInput, Recorder<InputMessage>) {
    let (input, sent) = StageInput.controlling(trackpad: true, haptics: heard?.player ?? .none) { heard != nil }
    return (input, sent)
  }

  private func sample(_ moved: CGPoint, at time: Duration) -> FingerSample {
    FingerSample(point: CGPoint(x: origin.x + moved.x, y: origin.y + moved.y), time: time)
  }

  // One finger lands on the pad, with the drag lock on or off.
  private func land(
    _ input: StageInput,
    at time: Duration,
    stroke: FingerStroke = .pointer(Click.primary),
    locks: Bool = false
  ) {
    input.fingerLanded(at: time)
    input.padLanded(sample(.zero, at: time), stroke: stroke, locks: locks, in: picture)
  }

  private func tap(_ input: StageInput, landing: Duration, lifting: Duration, locks: Bool = false) {
    land(input, at: landing, locks: locks)
    _ = input.padLifted(sample(.zero, at: lifting), cancelled: false, in: travel)
  }

  // A tap, then a touch that rests, is prepared and moves: a drag, its button down.
  private func drag(_ input: StageInput, locks: Bool = false, by distance: CGFloat = 20, from start: Duration = .zero) {
    tap(input, landing: start, lifting: start + .milliseconds(60), locks: locks)
    land(input, at: start + .milliseconds(200), locks: locks)
    _ = input.padWoke(at: start + rests, in: travel)
    _ = input.padMoved([sample(CGPoint(x: distance, y: 0), at: start + rests + .milliseconds(16))], in: travel)
  }

  // The trackpad's lesson practised up to its drag, each step passed as the person would and seen first.
  private func lessonAtDrag(_ clock: ManualClock) -> (StageInput, Recorder<InputMessage>) {
    let (input, sent) = StageInput.controlling(trackpad: true, clock: clock)
    input.lessonAgain()
    clock.advance(by: TrackpadLesson.seen)
    let slide = CGPoint(x: TrackpadLesson.moveTravel, y: 0)
    let finger = FingerMove(travel: slide, speed: 50, time: .zero, display: picture, room: picture.width)
    input.pointerMoved(finger, in: picture)
    clock.advance(by: TrackpadLesson.seen)
    input.tap(Click.primary, at: origin, in: picture, time: .zero)
    clock.advance(by: TrackpadLesson.seen)
    let scroll = CGPoint(x: 0, y: TrackpadLesson.scrollTravel)
    input.touchScroll(scroll, at: origin, picture: picture, display: picture, phase: .began)
    input.touchScroll(.zero, at: origin, picture: picture, display: picture, phase: .ended)
    clock.advance(by: TrackpadLesson.seen)
    input.tap(Click.secondary, at: origin, in: picture, time: .zero)
    clock.advance(by: TrackpadLesson.seen)
    return (input, sent)
  }

  // A touch soon after that rests and moves: a drag if a tap armed it.
  private func restAndMove(_ input: StageInput) {
    land(input, at: .milliseconds(200))
    _ = input.padWoke(at: rests, in: travel)
    _ = input.padMoved([sample(CGPoint(x: 20, y: 0), at: rests + .milliseconds(16))], in: travel)
  }

  private func clicks(_ sent: Recorder<InputMessage>) -> [Click] {
    sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
  }

  private func clicks<Value>(_ sent: Recorder<InputMessage>, _ value: KeyPath<Click, Value>) -> [Value] {
    let all = clicks(sent)
    return all.map { $0[keyPath: value] }
  }

  private func downs(_ sent: Recorder<InputMessage>) -> [Click] {
    let all = clicks(sent)
    return all.filter(\.down)
  }

  private func ups(_ sent: Recorder<InputMessage>) -> [Click] {
    let all = clicks(sent)
    return all.filter { !$0.down }
  }

  private func moves(_ sent: Recorder<InputMessage>) -> [Pointer] {
    sent.all.compactMap { if case .pointer(let pointer) = $0 { pointer } else { nil } }
  }
}
