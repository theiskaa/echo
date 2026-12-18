import CoreGraphics
import EchoFront
import EchoTestClock
import EchoTestSupport
import EchoUI
import EchoWire
import Observation
import Synchronization
import Testing

@testable import EchoMobile

@MainActor
struct StageInputTouchTests {
  private let picture = CGSize(width: 1000, height: 500)
  private let landed = CGPoint(x: 100, y: 100)
  // The middle of the picture on the wire, where Trackpad mode's pointer starts.
  private let half: UInt16 = 32_768
  // Escape's HID usage, as `UIKey.keyCode` gives it.
  private let escape = 0x29

  @Test("a tap in Touch mode moves the pointer there and clicks at once, a counted tap where its row began")
  func touchTap() throws {
    let (input, sent) = StageInput.controlling()
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    input.tap(Click.primary, at: CGPoint(x: 110, y: 112), in: picture, time: .milliseconds(300))
    let (x, y) = StagePointer.position(landed, in: picture)
    #expect(
      sent.all == [
        try move(x, y), try click(down: true, count: 1, x, y), try click(down: false, count: 1, x, y),
        try move(x, y), try click(down: true, count: 2, x, y), try click(down: false, count: 2, x, y),
      ]
    )
  }

  @Test("a finger's tap leaves touch as what the person last used, which brings the keys row")
  func tapIsTouch() {
    let (input, _) = StageInput.controlling()
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    #expect(input.lastInput == .touch)
  }

  @Test("a finger landing long after a tap in Trackpad mode only moves the drawn pointer")
  func lateFingerMoves() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    input.fingerLanded(at: .seconds(5))
    let before = sent.all.count
    input.pointerMoved(finger(CGPoint(x: 10, y: 0), at: .seconds(5)), in: picture)
    let moved = Array(sent.all.dropFirst(before))
    #expect(moved.count == 1)
    guard case .pointer(let pointer) = moved.first else {
      Issue.record("the pointer didn't move")
      return
    }
    #expect(pointer.buttons.isEmpty)
  }

  @Test("while the lesson is practised neither the pointer's moves nor a tap reach the Mac, though they pass steps")
  func practiceKeepsClicksHere() {
    let clock = ManualClock()
    let heard = HapticsHeard()
    let (input, sent) = StageInput.kept(clock: clock, haptics: heard.player) { true }
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    input.pointerMoved(finger(CGPoint(x: TrackpadLesson.moveTravel, y: 0), at: .seconds(1)), in: picture)
    #expect(input.lesson?.step == .click)
    clock.advance(by: TrackpadLesson.seen)
    input.tap(Click.primary, at: landed, in: picture, time: .seconds(2))
    #expect(input.lesson?.step == .scroll)
    #expect(heard.played.filter { $0 == .success }.count == 2)
    #expect(sent.all.isEmpty)
  }

  @Test("a finger on its way to passing the lesson's step tells no view, and the step passing tells one")
  func lessonTravelTellsNoView() {
    let clock = ManualClock()
    let (input, _) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    let told = Mutex(0)
    withObservationTracking {
      _ = input.lessonStep
      _ = input.practising
    } onChange: {
      told.withLock { $0 += 1 }
    }
    let half = CGPoint(x: TrackpadLesson.moveTravel / 2, y: 0)
    input.pointerMoved(finger(half, at: .seconds(1)), in: picture)
    #expect(told.withLock { $0 } == 0)
    input.pointerMoved(finger(half, at: .seconds(1)), in: picture)
    #expect(input.lessonStep == .click)
    #expect(told.withLock { $0 } == 1)
  }

  @Test("the lesson's end sends the Mac's pointer once to where practice moved the drawn one")
  func lessonEndTellsThePointer() throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    input.pointerMoved(finger(CGPoint(x: 30, y: 0), at: .seconds(1)), in: picture)
    #expect(sent.all.isEmpty)
    input.skipLesson()
    let (x, y) = StagePointer.position(input.pointerPoint(in: picture), in: picture)
    #expect(sent.all == [try move(x, y)])
  }

  @Test("a tap practised counts with no click after it, so after Skip the next ones are single")
  func practiceTapLeavesNoTrace() throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    pass(input)
    clock.advance(by: TrackpadLesson.seen)
    input.tap(Click.primary, at: landed, in: picture, time: .seconds(2))
    #expect(input.lesson?.step == .scroll)
    input.skipLesson()
    input.fingerLanded(at: .seconds(2) + .milliseconds(200))
    input.pointerMoved(finger(CGPoint(x: 10, y: 0), at: .seconds(2) + .milliseconds(250)), in: picture)
    input.tap(Click.primary, at: landed, in: picture, time: .seconds(2) + .milliseconds(400))
    let clicks = sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    #expect(clicks.map(\.down) == [true, false])
    #expect(clicks.map(\.count) == [1, 1])
  }

  @Test("a hold or a drag practised during the lesson leaves the next click after it single")
  func practiceHoldLeavesNoCount() throws {
    let clock = ManualClock()
    let (input, sent) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    input.holdPressed(Click.primary, at: landed, in: picture, time: .zero)
    input.holdLifted(Click.primary, in: picture)
    input.skipLesson()
    input.tap(Click.primary, at: landed, in: picture, time: .milliseconds(200))
    let clicks = sent.all.compactMap { if case .click(let click) = $0 { click } else { nil } }
    #expect(clicks.map(\.count) == [1, 1])
  }

  @Test(
    "a tap, a hold or a scroll practised leaves the keys row as it is: Switch Apps stays open and a latched ⇧ unused"
  )
  func practiceLeavesTheRow() {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    input.startLesson()
    let isKey: (InputMessage) -> Bool = { if case .key = $0 { true } else { false } }
    input.tapRow(.shift)
    var before = sent.all.count
    practise(input)
    #expect(input.row.latches[.shift] == .once)
    #expect(!sent.all[before...].contains(where: isKey))
    input.row(.press(.switchApps), at: .zero)
    before = sent.all.count
    practise(input)
    #expect(input.keys.isSwitching)
    #expect(!sent.all[before...].contains(where: isKey))
  }

  @Test("Skip before any move sends the Mac's pointer nowhere")
  func skipMovesNothing() {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    input.startLesson()
    input.skipLesson()
    #expect(sent.all.isEmpty)
  }

  @Test("a practised press that comes up away from the drawn pointer sends the Mac nothing until the lesson ends")
  func practisedUpGoesToTheDrawnPointer() {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    input.startLesson()
    input.press(Click.primary, at: landed, in: picture, time: .zero, by: .touch, reach: ClickCount.pointerReach)
    let tip = CGPoint(x: 800, y: 400)
    input.move(to: tip, in: picture)
    let (x, y) = StagePointer.position(input.pointerPoint(in: picture), in: picture)
    input.release(Click.primary, at: tip, in: picture)
    #expect(sent.all.isEmpty)
    input.skipLesson()
    #expect(sent.all.last == (try? move(x, y)))
    let atTip = StagePointer.position(tip, in: picture)
    #expect(sent.all.last != (try? move(atTip.x, atTip.y)))
  }

  @Test("a practised press still down as the lesson ends sends the drawn pointer only as it comes up")
  func practisedPressHeldPastTheEnd() {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    input.startLesson()
    input.press(Click.primary, at: landed, in: picture, time: .zero, by: .touch, reach: ClickCount.pointerReach)
    input.move(to: CGPoint(x: 800, y: 400), in: picture)
    input.skipLesson()
    #expect(sent.all.isEmpty)
    input.release(Click.primary, at: landed, in: picture)
    let (x, y) = StagePointer.position(input.pointerPoint(in: picture), in: picture)
    #expect(sent.all == [try? move(x, y)].compactMap(\.self))
  }

  @Test("while the lesson is practised a system swipe and a three-finger tap send the Mac nothing")
  func practiceSwipesStayHere() {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    input.startLesson()
    swipe(input, CGPoint(x: -400, y: 0))
    input.lookUp(at: landed, in: picture)
    #expect(!sent.all.contains { if case .systemAction = $0 { true } else { false } })
    input.skipLesson()
    swipe(input, CGPoint(x: -400, y: 0))
    #expect(sent.all.contains { if case .systemAction = $0 { true } else { false } })
  }

  @Test("a Pencil's squeeze while practised clicks nothing and doesn't pass the right-click step")
  func squeezeIsNoStep() {
    let clock = ManualClock()
    let (input, sent) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    for _ in 0..<3 {
      clock.advance(by: TrackpadLesson.seen)
      pass(input)
    }
    #expect(input.lesson?.step == .rightClick)
    clock.advance(by: TrackpadLesson.seen)
    input.tap(Click.secondary, at: landed, in: picture, time: .seconds(3), fingers: false)
    #expect(input.lesson?.step == .rightClick)
    #expect(!sent.all.contains { if case .click = $0 { true } else { false } })
  }

  @Test("Show Me Again starts a lesson under way over at its first step")
  func lessonAgainStartsOver() {
    let clock = ManualClock()
    let (input, _) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    pass(input)
    #expect(input.lesson?.step == .click)
    input.lessonAgain()
    #expect(input.lesson?.step == .move)
    #expect(!input.lessonEnded)
  }

  @Test("what is done the moment the lesson begins doesn't pass its step, nor anything in Touch mode")
  func unseenAndTouchDontPass() {
    let clock = ManualClock()
    let (input, _) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    input.pointerMoved(finger(CGPoint(x: TrackpadLesson.moveTravel, y: 0), at: .seconds(1)), in: picture)
    #expect(input.lesson?.step == .move)
    input.touchMode = .touch
    clock.advance(by: TrackpadLesson.seen)
    input.pointerMoved(finger(CGPoint(x: TrackpadLesson.moveTravel, y: 0), at: .seconds(1)), in: picture)
    #expect(input.lesson?.step == .move)
    #expect(!input.practising)
  }

  @Test("a lesson that comes back into sight, as control returns after a cover, stands its step again first")
  func backInSightStandsAgain() {
    let clock = ManualClock()
    let (input, _) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    clock.advance(by: TrackpadLesson.seen)
    input.cover(true)
    input.cover(false)
    useTrackpad(input, travel: TrackpadLesson.moveTravel)
    #expect(input.lesson?.step == .move)
    clock.advance(by: TrackpadLesson.seen)
    useTrackpad(input, travel: TrackpadLesson.moveTravel)
    #expect(input.lesson?.step == .click)
  }

  @Test("skipping after a practised tap ends the lesson for good, and the next tap clicks on the Mac, once")
  func skipEndsPractice() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    input.startLesson()
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    #expect(!sent.all.contains { if case .click = $0 { true } else { false } })
    input.skipLesson()
    #expect(input.lesson == nil)
    #expect(input.lessonEnded)
    input.tap(Click.primary, at: landed, in: picture, time: .milliseconds(200))
    #expect(sent.all.contains(try click(down: true, count: 1, half, half)))
    #expect(sent.all.contains(try click(down: false, count: 1, half, half)))
  }

  @Test("a secondary hold's drag doesn't pass the drag's step, which is a tap's, a pause's and a move's")
  func secondaryDragIsNoStep() {
    let clock = ManualClock()
    let (input, _) = StageInput.kept(clock: clock)
    input.show(.controlling)
    input.touchMode = .trackpad
    input.startLesson()
    for _ in PadGesture.allCases.prefix(PadGesture.drag.rawValue) {
      clock.advance(by: TrackpadLesson.seen)
      pass(input)
    }
    clock.advance(by: TrackpadLesson.seen)
    input.holdPressed(Click.secondary, at: landed, in: picture, time: .seconds(3))
    let far = finger(CGPoint(x: TrackpadLesson.dragTravel * 2, y: 0), at: .seconds(4))
    input.holdMoved(to: landed, as: far, in: picture)
    input.holdLifted(Click.secondary, in: picture)
    #expect(input.lesson?.step == .drag)
  }

  @Test("the room lays out as a trackpad in Trackpad mode watching or controlling, and takes fingers only controlling")
  func roomIsTrackpad() {
    let (input, _) = StageInput.controlling()
    for mode in [TouchMode.touch, .trackpad] {
      input.touchMode = mode
      for watching in [false, true] {
        input.show(watching ? .watching : .controlling)
        #expect(input.roomIsTrackpad == (mode == .trackpad))
        #expect(input.padIsLive == (mode == .trackpad && !watching))
      }
    }
  }

  @Test("a touch on the zoom's controls between two taps makes the second a single click, not a double click")
  func controlTouchForgetsTheCount() throws {
    let (input, sent) = StageInput.controlling()
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    input.controlTouched()
    input.tap(Click.primary, at: landed, in: picture, time: .milliseconds(200))
    let (x, y) = StagePointer.position(landed, in: picture)
    #expect(sent.all.last == .click(try #require(Click(button: Click.primary, down: false, count: 1, x: x, y: y))))
  }

  @Test("a touch on the zoom's controls ends a coast, as a finger landing on the picture does")
  func controlTouchEndsCoast() {
    let (input, sent) = StageInput.controlling()
    let display = CGSize(width: 1000, height: 500)
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: display, phase: .began)
    input.touchScroll(.zero, at: landed, picture: picture, display: display, phase: .ended)
    #expect(input.touchLift(CGPoint(x: 0, y: -2_000), picture: picture, display: display, at: .zero))
    _ = input.coast(at: .milliseconds(20))
    input.controlTouched()
    #expect(sent.all.last == .scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended)))
    #expect(!input.isCoasting)
  }

  @Test("a squeeze of the Pencil begun while watching never clicks once control begins, and one begun controlling does")
  func squeezeSettledAsItBegins() {
    let (input, _) = StageInput.controlling()
    input.show(.watching)
    input.squeezeBegan()
    input.show(.controlling)
    #expect(!input.squeezeEnded())
    input.squeezeBegan()
    #expect(input.squeezeEnded())
    input.squeezeBegan()
    input.show(.watching)
    input.show(.controlling)
    #expect(!input.squeezeEnded())
  }

  @Test("a hold lets its button up where its drag last took the Mac's pointer")
  func holdEndsWhereItDragged() throws {
    let (input, sent) = StageInput.controlling()
    input.holdPressed(Click.primary, at: landed, in: picture, time: .zero)
    let dragged = CGPoint(x: 300, y: 200)
    input.holdMoved(to: dragged, as: finger(CGPoint(x: 200, y: 100), at: .milliseconds(100)), in: picture)
    input.holdLifted(Click.primary, in: picture)
    let (x, y) = StagePointer.position(dragged, in: picture)
    #expect(sent.all.last == .click(try #require(Click(button: Click.primary, down: false, count: 1, x: x, y: y))))
  }

  @Test("a hold acts where the finger is in Touch mode, and at the drawn pointer in Trackpad mode")
  func holdPlace() {
    let (input, _) = StageInput.controlling()
    #expect(input.holdPressed(Click.primary, at: landed, in: picture, time: .zero) == .finger(landed))
    input.holdLifted(Click.primary, in: picture)
    input.touchMode = .trackpad
    let pointer = input.pointerPoint(in: picture)
    #expect(input.holdPressed(Click.primary, at: landed, in: picture, time: .seconds(1)) == .pointer(pointer))
  }

  @Test("a tap while watching sends nothing, bounces Control, and leaves touch as what the person last used")
  func tapWhileWatching() {
    let (input, sent) = StageInput.kept()
    let bounces = Recorder<Int>()
    var events = StageEvents.none
    events.watchingInput = { bounces.record(bounces.all.count) }
    input.events = events
    input.show(.watching)
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    #expect(sent.all.isEmpty)
    #expect(bounces.all.count == 1)
    #expect(input.lastInput == .touch)
  }

  @Test("a tap on a covered picture asks for what covers it to go, sends nothing and doesn't bounce Control")
  func tapWhileCovered() {
    let (input, sent) = StageInput.controlling()
    let asked = Recorder<String>()
    var events = StageEvents.none
    events.watchingInput = { asked.record("bounce") }
    events.uncover = { asked.record("uncover") }
    input.events = events
    input.cover(true)
    let before = sent.all
    #expect(input.tap(Click.primary, at: landed, in: picture, time: .zero) == nil)
    #expect(sent.all == before)
    #expect(asked.all == ["uncover"])
  }

  @Test("a click, a Pencil's press or a hold on a covered picture asks for what covers it to go and sends nothing")
  func pressWhileCovered() {
    let (input, sent) = StageInput.controlling()
    let asked = Recorder<String>()
    var events = StageEvents.none
    events.watchingInput = { asked.record("bounce") }
    events.uncover = { asked.record("uncover") }
    input.events = events
    input.cover(true)
    let before = sent.all
    input.press(Click.primary, at: landed, in: picture, time: .zero, by: .keyOrClick, reach: ClickCount.pointerReach)
    input.release(Click.primary, at: landed, in: picture)
    input.press(Click.primary, at: landed, in: picture, time: .zero, by: .touch, reach: ClickCount.pointerReach)
    input.release(Click.primary, at: landed, in: picture)
    #expect(input.holdPressed(Click.primary, at: landed, in: picture, time: .zero) == nil)
    #expect(sent.all == before)
    #expect(asked.all == ["uncover", "uncover", "uncover"])
  }

  @Test("switching to Trackpad puts the drawn pointer where a finger last sent the Mac's pointer")
  func cursorStartsWhereThePointerWas() {
    let (input, _) = StageInput.controlling()
    input.tap(Click.primary, at: CGPoint(x: 250, y: 400), in: picture, time: .zero)
    input.touchMode = .trackpad
    let point = input.pointerPoint(in: picture)
    #expect(abs(point.x - 250) < 0.1 && abs(point.y - 400) < 0.1)
  }

  @Test("in Trackpad mode a tap clicks where a trackpad's pointer last left the Mac's")
  func cursorFollowsTheTrackpad() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    let hovered = CGPoint(x: 800, y: 400)
    input.move(to: hovered, in: picture)
    input.tap(Click.primary, at: landed, in: picture, time: .seconds(10))
    let (x, y) = StagePointer.position(hovered, in: picture)
    #expect(sent.all.contains(try click(down: true, count: 1, x, y)))
  }

  @Test("three fingers' swipe up sends Mission Control once, and down again sends it again to close it")
  func missionControl() {
    let (input, sent) = StageInput.controlling()
    swipe(input, CGPoint(x: 0, y: -90))
    swipe(input, CGPoint(x: 0, y: 90))
    #expect(sent.all == [action(.missionControl), action(.missionControl)])
  }

  @Test("a key between Mission Control and the swipe down makes it the front app's windows")
  func keyForgetsMissionControl() {
    let (input, sent) = StageInput.controlling()
    swipe(input, CGPoint(x: 0, y: -90))
    _ = input.began(.test(escape))
    swipe(input, CGPoint(x: 0, y: 90))
    #expect(sent.all.last == action(.appWindows))
  }

  @Test("Esc from the keys row after Mission Control forgets it, so the next swipe up opens it again")
  func rowKeyForgetsMissionControl() {
    let (input, sent) = StageInput.controlling()
    swipe(input, CGPoint(x: 0, y: -90))
    input.row(.press(.escape), at: .zero)
    input.row(.lift(.escape), at: .milliseconds(50))
    let before = sent.all.count
    swipe(input, CGPoint(x: 0, y: -90))
    #expect(Array(sent.all.dropFirst(before)) == [action(.missionControl)])
  }

  @Test("a system action lets no latch go and uses none up")
  func systemActionKeepsLatch() {
    let (input, sent) = StageInput.controlling()
    input.row(.press(.command), at: .zero)
    input.row(.lift(.command), at: .milliseconds(100))
    let before = sent.all.count
    input.systemAction(.showDesktop)
    #expect(Array(sent.all.dropFirst(before)) == [action(.showDesktop)])
    #expect(input.row.latches[.command] == .once)
  }

  @Test("Look Up goes at the fingers' middle in Touch mode, the pointer moving there first, and at the pointer else")
  func lookUp() throws {
    let (input, sent) = StageInput.controlling()
    input.lookUp(at: landed, in: picture)
    let (x, y) = StagePointer.position(landed, in: picture)
    #expect(sent.all == [try move(x, y), action(.lookUp)])
    input.touchMode = .trackpad
    input.lookUp(at: landed, in: picture)
    #expect(sent.all.last == action(.lookUp))
    #expect(sent.all.count == 3)
  }

  @Test("two fingers' scroll moves the pointer to their middle as it begins and goes as far as they moved, on the Mac")
  func touchScroll() throws {
    let (input, sent) = StageInput.controlling()
    let display = CGSize(width: 2000, height: 1000)
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: display, phase: .began)
    let (x, y) = StagePointer.position(landed, in: picture)
    let scroll = Scroll(dx: 0, dy: -2_000, lines: false, phase: .began, momentum: .none)
    #expect(sent.all == [try move(x, y), .scroll(scroll)])
  }

  @Test("in Trackpad mode two fingers' scroll goes where the pointer is drawn, and coasts after a flick")
  func trackpadScroll() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    let display = CGSize(width: 2000, height: 1000)
    let before = sent.all.count
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: display, phase: .began)
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: display, phase: .changed)
    input.touchScroll(.zero, at: landed, picture: picture, display: display, phase: .ended)
    let scrolled = Array(sent.all.dropFirst(before))
    #expect(
      scrolled == [
        try move(half, half),
        .scroll(Scroll(dx: 0, dy: -2_000, lines: false, phase: .began, momentum: .none)),
        .scroll(Scroll(dx: 0, dy: -2_000, lines: false, phase: .changed, momentum: .none)),
        .scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none)),
      ]
    )
    #expect(input.touchLift(CGPoint(x: 0, y: -2_000), picture: picture, display: display, at: .zero))
    #expect(input.coast(at: .milliseconds(20)))
    guard case .scroll(let coasting) = sent.all.last else {
      Issue.record("the scroll didn't coast")
      return
    }
    #expect(coasting.momentum == .began)
    #expect(coasting.dy < 0)
  }

  @Test("a first scroll in trackpad mode goes to the drawn pointer, after a reconnect or a display switch too")
  func firstScrollAtDrawnPointer() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    let began = Scroll(dx: 0, dy: -1_000, lines: false, phase: .began, momentum: .none)
    let ended = Scroll(dx: 0, dy: 0, lines: false, phase: .ended, momentum: .none)
    func scroll() {
      input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .began)
      input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
    }
    scroll()
    scroll()
    input.forgetPlaces()
    scroll()
    let told = try move(half, half)
    #expect(
      sent.all == [
        told, .scroll(began), .scroll(ended), .scroll(began), .scroll(ended), told, .scroll(began), .scroll(ended),
      ]
    )
  }

  @Test("in Trackpad mode a scroll after files were dropped goes to the drawn pointer, not where they landed")
  func scrollAfterDropAtDrawnPointer() throws {
    let (input, sent) = StageInput.controlling()
    input.touchMode = .trackpad
    for _ in 0..<2 {
      input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .began)
      input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
      input.filesDropped()
    }
    let told = try move(half, half)
    #expect(sent.all.filter { $0 == told }.count == 2)
  }

  @Test("a coast cut by a display switch is ended once, and a finger landing after it ends nothing more")
  func displaySwitchEndsCoast() {
    let (input, sent) = StageInput.controlling()
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .began)
    input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
    #expect(input.touchLift(CGPoint(x: 0, y: -2_000), picture: picture, display: picture, at: .zero))
    _ = input.coast(at: .milliseconds(20))
    input.displaySwitched()
    input.fence.awaitDisplay()
    input.fingerLanded(at: .milliseconds(40))
    let endings = sent.all.filter { $0 == .scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended)) }
    #expect(endings.count == 1)
    #expect(!input.isCoasting)
  }

  @Test("a tap while a display is awaited counts toward no double click, and the next tap there clicks once")
  func fencedTapCountsNothing() {
    let (input, sent) = StageInput.controlling()
    input.fence.awaitDisplay()
    let held = input.tap(Click.primary, at: landed, in: picture, time: .zero)
    input.fence.displayShown()
    input.tap(Click.primary, at: landed, in: picture, time: .milliseconds(200))
    let counts = sent.all.compactMap { message -> UInt8? in
      guard case .click(let click) = message else {
        return nil
      }
      return click.count
    }
    #expect(held == nil)
    #expect(counts == [1, 1])
  }

  @Test("Look Up by fingers or the row's key while a display is awaited looks nowhere, as on the display before")
  func fencedLookUpWaits() {
    let (input, sent) = StageInput.controlling()
    input.fence.awaitDisplay()
    input.lookUp(at: landed, in: picture)
    input.row(.press(.lookUp), at: .zero)
    input.row(.lift(.lookUp), at: .zero)
    #expect(!sent.all.contains { if case .systemAction = $0 { true } else { false } })
    input.fence.displayShown()
    input.lookUp(at: landed, in: picture)
    #expect(sent.all.contains { if case .systemAction = $0 { true } else { false } })
  }

  @Test("losing the key window lets a held button up where the pointer is, and the next tap clicks once")
  func windowLossReleasesButtons() throws {
    let (input, sent) = StageInput.controlling()
    input.holdPressed(Click.primary, at: landed, in: picture, time: .zero)
    input.leaveFront(in: picture)
    input.holdLifted(Click.primary, in: picture)
    let ups = sent.all.filter {
      if case .click(let click) = $0 { !click.down } else { false }
    }
    #expect(ups == [try click(down: false, count: 1, 6_554, 13_107)])
  }

  @Test("a finger that stops a coast and lifts still clicks nothing, and the next tap clicks")
  func brakeClicksNothing() {
    let (input, sent) = StageInput.controlling()
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: picture, phase: .began)
    input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
    #expect(input.touchLift(CGPoint(x: 0, y: -2_000), picture: picture, display: picture, at: .zero))
    _ = input.coast(at: .milliseconds(20))
    input.fingerLanded(at: .milliseconds(40))
    let braked = input.tap(Click.primary, at: landed, in: picture, time: .milliseconds(90))
    let clicksAfterBrake = sent.all.filter { if case .click = $0 { true } else { false } }
    input.fingerLanded(at: .milliseconds(600))
    input.tap(Click.primary, at: landed, in: picture, time: .milliseconds(650))
    let clicks = sent.all.filter { if case .click = $0 { true } else { false } }
    #expect(braked == nil)
    #expect(clicksAfterBrake.isEmpty)
    #expect(clicks.count == 2)
  }

  @Test("a finger touching ends a coast, as on a Mac's trackpad")
  func touchEndsCoast() {
    let (input, sent) = StageInput.controlling()
    let display = CGSize(width: 1000, height: 500)
    input.touchScroll(CGPoint(x: 0, y: -10), at: landed, picture: picture, display: display, phase: .began)
    input.touchScroll(.zero, at: landed, picture: picture, display: display, phase: .ended)
    #expect(input.touchLift(CGPoint(x: 0, y: -2_000), picture: picture, display: display, at: .zero))
    _ = input.coast(at: .milliseconds(20))
    input.fingerLanded(at: .milliseconds(30))
    #expect(sent.all.last == .scroll(Scroll(dx: 0, dy: 0, lines: false, phase: .none, momentum: .ended)))
    #expect(!input.isCoasting)
  }

  @Test("a swipe in from an edge sends the pointer to that edge of the display, with no click")
  func edge() throws {
    let (input, sent) = StageInput.controlling()
    input.reachEdge(CGPoint(x: 300, y: picture.height), in: picture)
    let (x, _) = StagePointer.position(CGPoint(x: 300, y: picture.height), in: picture)
    #expect(sent.all == [try move(x, UInt16.max)])
  }

  @Test("the Pencil's hover moves the Mac's pointer as touch, and a squeeze clicks the secondary button there")
  func pencilSqueeze() throws {
    let (input, sent) = StageInput.controlling()
    input.hardwareKeyboard = true
    input.move(to: landed, in: picture, by: .touch)
    input.move(to: CGPoint(x: -40, y: 100), in: picture, by: .touch)
    #expect(input.lastInput == .touch)
    input.tap(Click.secondary, at: input.pointerPoint(in: picture), in: picture, time: .zero)
    let (x, y) = StagePointer.position(landed, in: picture)
    let down = try #require(Click(button: Click.secondary, down: true, count: 1, x: x, y: y))
    let up = try #require(Click(button: Click.secondary, down: false, count: 1, x: x, y: y))
    #expect(sent.all.suffix(2) == [.click(down), .click(up)])
  }

  @Test("two taps of the Pencil within a trackpad's reach count one, then two")
  func pencilTaps() {
    let (input, sent) = StageInput.controlling()
    let reach = ClickCount.pointerReach
    input.press(Click.primary, at: landed, in: picture, time: .zero, by: .touch, reach: reach)
    input.release(Click.primary, at: landed, in: picture)
    let near = CGPoint(x: 103, y: 100)
    input.press(Click.primary, at: near, in: picture, time: .milliseconds(300), by: .touch, reach: reach)
    let counts = sent.all.compactMap { message -> UInt8? in
      guard case .click(let click) = message, click.down else {
        return nil
      }
      return click.count
    }
    #expect(counts == [1, 2])
  }

  @Test("a press of the Pencil while watching sends nothing and bounces Control")
  func pencilWhileWatching() {
    let (input, sent) = StageInput.kept()
    let bounces = Recorder<Int>()
    var events = StageEvents.none
    events.watchingInput = { bounces.record(bounces.all.count) }
    input.events = events
    input.show(.watching)
    let reach = ClickCount.pointerReach
    #expect(input.press(Click.primary, at: landed, in: picture, time: .zero, by: .touch, reach: reach) == .watching)
    #expect(sent.all.isEmpty)
    #expect(bounces.all.count == 1)
  }

  // Three fingers swiping as far as `travel`, then lifting.
  // A slow finger's step over a display the picture's own size.
  private func finger(_ travel: CGPoint, at time: Duration) -> FingerMove {
    FingerMove(travel: travel, speed: 50, time: time, display: picture, room: picture.width)
  }

  // A finger moves Trackpad mode's pointer, then a tap clicks.
  private func useTrackpad(_ input: StageInput, travel: CGFloat) {
    input.pointerMoved(finger(CGPoint(x: travel, y: 0), at: .seconds(1)), in: picture)
    input.tap(Click.primary, at: landed, in: picture, time: .seconds(2))
  }

  // A tap, then a hold that lets go, then two fingers scrolling, a trackpad's scroll and a wheel's step.
  private func practise(_ input: StageInput) {
    input.tap(Click.primary, at: landed, in: picture, time: .zero)
    input.holdPressed(Click.primary, at: landed, in: picture, time: .seconds(1))
    input.holdLifted(Click.primary, in: picture)
    let travel = CGPoint(x: 0, y: 40)
    input.touchScroll(travel, at: landed, picture: picture, display: picture, phase: .began)
    input.touchScroll(travel, at: landed, picture: picture, display: picture, phase: .changed)
    input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
    input.scroll(travel, phase: .began, at: landed, in: picture)
    input.scroll(.zero, phase: .ended, at: landed, in: picture)
    input.wheel(travel, at: landed, begins: true, in: picture)
  }

  // The lesson's step under way is passed as the person would pass it, short of the drag.
  private func pass(_ input: StageInput) {
    switch input.lesson?.step {
    case .move:
      input.pointerMoved(finger(CGPoint(x: TrackpadLesson.moveTravel, y: 0), at: .seconds(1)), in: picture)
    case .click:
      input.tap(Click.primary, at: landed, in: picture, time: .seconds(1))
    case .scroll:
      let travel = CGPoint(x: 0, y: TrackpadLesson.scrollTravel)
      input.touchScroll(travel, at: landed, picture: picture, display: picture, phase: .began)
      input.touchScroll(.zero, at: landed, picture: picture, display: picture, phase: .ended)
    case .rightClick:
      input.tap(Click.secondary, at: landed, in: picture, time: .seconds(2))
    case .drag, .regrip, .drop, nil:
      break
    }
  }

  private func swipe(_ input: StageInput, _ travel: CGPoint) {
    input.swipeBegan(.three)
    input.swipeMoved(by: travel)
    input.swipeEnded()
  }

  private func action(_ action: SystemAction) -> InputMessage {
    .systemAction(SystemActionRequest(action))
  }

  private func move(_ x: UInt16, _ y: UInt16) throws -> InputMessage {
    .pointer(try #require(Pointer(x: x, y: y, buttons: [])))
  }

  private func click(down: Bool, count: UInt8, _ x: UInt16, _ y: UInt16) throws -> InputMessage {
    .click(try #require(Click(button: Click.primary, down: down, count: count, x: x, y: y)))
  }

}
