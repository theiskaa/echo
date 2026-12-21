import CoreGraphics
import EchoWire
import Testing

@testable import EchoMobile

struct FingerGesturesTests {
  private typealias Step = FingerGestures.Step

  private let left = CGPoint(x: -15, y: 0)

  // A time on the touches' clock, so many milliseconds after the first finger landed.
  private func after(_ milliseconds: Int) -> Duration {
    .seconds(51_081) + .milliseconds(milliseconds)
  }

  // The system actions the steps' swipes send, as the stage's swipe reads them.
  private func actions(of steps: [Step]) -> [SystemAction] {
    var swipe = SystemSwipe()
    var actions: [SystemAction] = []
    for step in steps {
      switch step {
      case .swipeBegan:
        swipe.began(.three)
      case .two(.swipeBegan):
        swipe.began(.twoFromRightEdge)
      case .swipeMoved(let travel), .two(.swipeMoved(let travel)):
        if let action = swipe.moved(by: travel) {
          actions.append(action)
        }
      case .swipeEnded, .two(.swipeEnded):
        swipe.ended()
      default:
        break
      }
    }
    return actions
  }

  // The scrolls among the steps.
  private func scrolls(of steps: [Step]) -> [Step] {
    steps.filter {
      if case .two(.scroll) = $0 {
        return true
      }
      return false
    }
  }

  // Two fingers land moving and a third `stagger` later, as the iPad logged a three-finger swipe that failed; all
  // three then move `frames` touch frames by `step` each and lift. The two fingers' pan and pinch report all along,
  // the pinch spread wide.
  private func staggeredSwipe(by step: CGPoint, stagger: Int, frames: Int = 10) -> [Step] {
    var gestures = FingerGestures()
    var steps = gestures.landed(at: after(0)) + gestures.landed(at: after(0))
    gestures.paired(middle: .zero, spread: 100, at: after(0), scrolls: true)
    gestures.twoBegan(rightEdge: false)
    if stagger > 0 {
      gestures.travelled(by: step, at: after(stagger / 2))
      gestures.paired(middle: step, spread: 100, at: after(stagger / 2), scrolls: true)
      steps += gestures.twoMoved(by: step)
    }
    steps += gestures.landed(at: after(stagger))
    for frame in 1...frames {
      gestures.travelled(by: step, at: after(stagger + 16 * frame))
      gestures.paired(middle: step, spread: 130, at: after(stagger + 16 * frame), scrolls: true)
      steps += gestures.twoMoved(by: step)
      let pinches = gestures.pinches(controlling: true)
      #expect(!pinches)
      steps += gestures.threeMoved()
    }
    for _ in 1...3 {
      gestures.lifted(at: after(stagger + 16 * frames + 30))
    }
    steps += gestures.twoLifted(cancelled: false)
    steps += gestures.threeLifted(cancelled: false)
    return steps
  }

  @Test("two fingers landing moving and a third 17 ms later, as the iPad logged, scroll nothing and swipe once")
  func loggedSwipe() {
    let steps = staggeredSwipe(by: left, stagger: 17)
    #expect(scrolls(of: steps).isEmpty)
    #expect(steps.filter { $0 == .swipeBegan }.count == 1)
    #expect(steps.last == .swipeEnded)
    #expect(actions(of: steps) == [.desktopRight])
  }

  @Test(
    "three fingers' swipe is decided right up, down, left and right, however late the third lands inside the settle time",
    arguments: [
      (CGPoint(x: 0, y: -15), SystemAction.missionControl),
      (CGPoint(x: 0, y: 15), .appWindows),
      (CGPoint(x: -15, y: 0), .desktopRight),
      (CGPoint(x: 15, y: 0), .desktopLeft),
    ],
    [0, 17, 33, 49]
  )
  func directions(swipe: (step: CGPoint, action: SystemAction), stagger: Int) {
    let steps = staggeredSwipe(by: swipe.step, stagger: stagger)
    #expect(scrolls(of: steps).isEmpty)
    #expect(actions(of: steps) == [swipe.action])
  }

  @Test("three fingers' swipe is measured from where they were as the third landed, not from the first two")
  func measuredFromTheThird() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: CGPoint(x: -40, y: 0), at: after(10))
    _ = gestures.landed(at: after(17))
    gestures.travelled(by: CGPoint(x: -30, y: 0), at: after(70))
    #expect(gestures.threeMoved() == [.swipeBegan, .swipeMoved(CGPoint(x: -30, y: 0))])
  }

  @Test("two fingers alone scroll once the count has settled, half what they moved meanwhile going first")
  func twoScrollAfterTheSettle() {
    var gestures = FingerGestures()
    let down = CGPoint(x: 0, y: 14)
    _ = gestures.landed(at: after(0))
    #expect(gestures.landed(at: after(10)).isEmpty)
    gestures.paired(middle: .zero, spread: 100, at: after(10), scrolls: true)
    gestures.twoBegan(rightEdge: false)
    for (frame, time) in [26, 42].enumerated() {
      gestures.travelled(by: down, at: after(time))
      gestures.paired(middle: CGPoint(x: 0, y: 14 * CGFloat(frame + 1)), spread: 100, at: after(time), scrolls: true)
      #expect(gestures.twoMoved(by: down).isEmpty)
    }
    gestures.travelled(by: down, at: after(60))
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(CGPoint(x: 0, y: 21), .began))])
    gestures.travelled(by: down, at: after(76))
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(CGPoint(x: 0, y: 24.5), .changed))])
    gestures.lifted(at: after(300))
    gestures.lifted(at: after(300))
    let lifted = gestures.twoLifted(cancelled: false)
    #expect(lifted == [.two(.scroll(CGPoint(x: 0, y: 10.5), .changed)), .two(.scroll(.zero, .ended))])
  }

  @Test("three fingers landing together swipe once the count has settled")
  func threeTogether() {
    var gestures = FingerGestures()
    for _ in 1...3 {
      _ = gestures.landed(at: after(0))
    }
    gestures.travelled(by: CGPoint(x: 0, y: -40), at: after(33))
    #expect(gestures.threeMoved().isEmpty)
    gestures.travelled(by: CGPoint(x: 0, y: -40), at: after(50))
    let steps = gestures.threeMoved()
    #expect(steps == [.swipeBegan, .swipeMoved(CGPoint(x: 0, y: -80))])
    #expect(actions(of: steps) == [.missionControl])
  }

  @Test("three fingers that swipe and lift before the count settled swipe as they lift")
  func quickSwipe() {
    var gestures = FingerGestures()
    for _ in 1...3 {
      _ = gestures.landed(at: after(0))
    }
    gestures.travelled(by: CGPoint(x: 90, y: 0), at: after(30))
    #expect(gestures.threeMoved().isEmpty)
    for _ in 1...3 {
      gestures.lifted(at: after(40))
    }
    let steps = gestures.threeLifted(cancelled: false)
    #expect(steps == [.swipeBegan, .swipeMoved(CGPoint(x: 90, y: 0)), .swipeEnded])
    #expect(actions(of: steps) == [.desktopLeft])
  }

  @Test("a third finger landing 200 ms into a scroll ends it there, to coast nowhere, and the three swipe from then")
  func thirdFingerLate() {
    var gestures = FingerGestures()
    let down = CGPoint(x: 0, y: 20)
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(5))
    gestures.paired(middle: .zero, spread: 100, at: after(5), scrolls: true)
    gestures.twoBegan(rightEdge: false)
    gestures.travelled(by: down, at: after(60))
    gestures.paired(middle: down, spread: 100, at: after(60), scrolls: true)
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(CGPoint(x: 0, y: 10), .began))])
    #expect(gestures.landed(at: after(200)) == [.two(.scroll(.zero, .ended)), .pictureScrollEnded])
    gestures.travelled(by: left, at: after(216))
    #expect(gestures.twoMoved(by: left).isEmpty)
    #expect(gestures.threeMoved().isEmpty)
    gestures.travelled(by: left, at: after(250))
    #expect(gestures.threeMoved() == [.swipeBegan, .swipeMoved(CGPoint(x: -30, y: 0))])
    for _ in 1...3 {
      gestures.lifted(at: after(400))
    }
    #expect(gestures.twoLifted(cancelled: false).isEmpty)
  }

  @Test("a finger lifting early from three fingers' swipe scrolls, coasts, pinches and moves nothing")
  func liftsEarly() {
    var gestures = FingerGestures()
    for _ in 1...3 {
      _ = gestures.landed(at: after(0))
    }
    gestures.travelled(by: CGPoint(x: -80, y: 0), at: after(80))
    #expect(actions(of: gestures.threeMoved()) == [.desktopRight])
    gestures.lifted(at: after(120))
    gestures.twoBegan(rightEdge: false)
    gestures.travelled(by: left, at: after(136))
    #expect(gestures.twoMoved(by: left).isEmpty)
    gestures.paired(middle: .zero, spread: 100, at: after(130), scrolls: true)
    gestures.paired(middle: .zero, spread: 150, at: after(136), scrolls: true)
    let pinches = gestures.pinches(controlling: true)
    #expect(!pinches)
    gestures.lifted(at: after(150))
    #expect(gestures.twoLifted(cancelled: false).isEmpty)
    #expect(gestures.slid(by: left, at: after(136)).isEmpty)
    gestures.lifted(at: after(170))
    #expect(gestures.slideEnded(by: .zero, cancelled: false, at: after(170)).isEmpty)
    #expect(!gestures.taps(1))
    #expect(!gestures.taps(2))
  }

  @Test("a second finger landing ends the first's slide, and the two scroll")
  func pointerThenScroll() {
    var gestures = FingerGestures()
    let down = CGPoint(x: 0, y: 12)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: down, at: after(20))
    #expect(gestures.slid(by: down, at: after(20)).isEmpty)
    gestures.travelled(by: down, at: after(52))
    #expect(
      gestures.slid(by: down, at: after(52)) == [.slideBegan(CGPoint(x: 0, y: 24 - StageGesture.tapSlack))]
    )
    #expect(gestures.slid(by: down, at: after(52)) == [.slideMoved(down)])
    #expect(gestures.landed(at: after(300)) == [.slideEnded])
    gestures.paired(middle: .zero, spread: 100, at: after(300), scrolls: true)
    gestures.twoBegan(rightEdge: false)
    gestures.travelled(by: down, at: after(316))
    gestures.paired(middle: down, spread: 100, at: after(316), scrolls: true)
    #expect(gestures.slid(by: down, at: after(316)).isEmpty)
    #expect(gestures.twoMoved(by: down).isEmpty)
    gestures.travelled(by: down, at: after(350))
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(CGPoint(x: 0, y: 12), .began))])
    #expect(gestures.slideEnded(by: .zero, cancelled: false, at: after(360)).isEmpty)
  }

  @Test("a stroke whose last callback carries movement ends where the finger lifted")
  func liftCarriesMovement() {
    var gestures = FingerGestures()
    let far = CGPoint(x: 30, y: 0)
    let last = CGPoint(x: 7, y: -2)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: far, at: after(60))
    #expect(
      gestures.slid(by: far, at: after(60)) == [.slideBegan(CGPoint(x: 30 - StageGesture.tapSlack, y: 0))]
    )
    gestures.travelled(by: last, at: after(80))
    gestures.lifted(at: after(80))
    #expect(
      gestures.slideEnded(by: last, cancelled: false, at: after(80)) == [.slideMoved(last), .slideEnded]
    )
  }

  @Test("a second finger landing inside the settle time drops what the first slid, so nothing slides")
  func pointerDropped() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: left, at: after(10))
    #expect(gestures.slid(by: left, at: after(10)).isEmpty)
    #expect(gestures.landed(at: after(17)).isEmpty)
    gestures.travelled(by: left, at: after(100))
    #expect(gestures.slid(by: left, at: after(100)).isEmpty)
    gestures.lifted(at: after(200))
    gestures.lifted(at: after(200))
    #expect(gestures.slideEnded(by: .zero, cancelled: false, at: after(200)).isEmpty)
  }

  @Test("one finger that slid and lifted before the count settled slides by all it went past the slack")
  func quickPointerMove() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: left, at: after(16))
    #expect(gestures.slid(by: left, at: after(16)).isEmpty)
    gestures.lifted(at: after(30))
    let past = CGPoint(x: left.x + StageGesture.tapSlack, y: 0)
    #expect(
      gestures.slideEnded(by: .zero, cancelled: false, at: after(30)) == [.slideBegan(past), .slideEnded]
    )
  }

  @Test("a finger that slid less than a tap's slack never slides, and lifting soon taps")
  func slidTap() {
    var gestures = FingerGestures()
    let nudge = CGPoint(x: 4, y: 3)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: nudge, at: after(60))
    #expect(gestures.slid(by: nudge, at: after(60)).isEmpty)
    #expect(gestures.slid(by: nudge, at: after(60)).isEmpty)
    gestures.lifted(at: after(120))
    #expect(gestures.slideEnded(by: .zero, cancelled: false, at: after(120)) == [.slideTapped])
  }

  @Test("a short slide slower than a tap goes by all it travelled as it lifts, and clicks nothing")
  func slowNudge() {
    var gestures = FingerGestures()
    let nudge = CGPoint(x: 6, y: 0)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: nudge, at: after(60))
    #expect(gestures.slid(by: nudge, at: after(60)).isEmpty)
    gestures.lifted(at: after(300))
    #expect(
      gestures.slideEnded(by: .zero, cancelled: false, at: after(300)) == [.slideBegan(nudge), .slideEnded]
    )
  }

  @Test("a finger still short of the slack once a tap's time has passed slides by all it travelled")
  func slowNudgeMoves() {
    var gestures = FingerGestures()
    let nudge = CGPoint(x: 3, y: 0)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: nudge, at: after(100))
    #expect(gestures.slid(by: nudge, at: after(100)).isEmpty)
    gestures.travelled(by: nudge, at: after(260))
    #expect(gestures.slid(by: nudge, at: after(260)) == [.slideBegan(CGPoint(x: 6, y: 0))])
    #expect(gestures.slid(by: nudge, at: after(270)) == [.slideMoved(nudge)])
  }

  @Test("once a tap's time has passed a finger's first move slides by all of it, however far it went")
  func lateMoveIsWhole() {
    for length in stride(from: 1 as CGFloat, through: 30, by: 1) {
      var gestures = FingerGestures()
      let move = CGPoint(x: length, y: 0)
      _ = gestures.landed(at: after(0))
      gestures.travelled(by: move, at: after(300))
      #expect(gestures.slid(by: move, at: after(300)) == [.slideBegan(move)])
    }
  }

  @Test("a swipe in from an edge waits for the count to settle at one finger, and a second finger drops it")
  func edgeSwipe() {
    var gestures = FingerGestures()
    let edge = CGPoint(x: 400, y: 848)
    _ = gestures.landed(at: after(0))
    #expect(gestures.edgeSwiped(to: edge).isEmpty)
    gestures.travelled(by: left, at: after(60))
    #expect(gestures.edgeSwipeMoved(cancelled: false) == [.edge(edge)])
    #expect(gestures.edgeSwipeMoved(cancelled: false).isEmpty)
    gestures.lifted(at: after(100))
    _ = gestures.landed(at: after(1_000))
    #expect(gestures.edgeSwiped(to: edge).isEmpty)
    _ = gestures.landed(at: after(1_017))
    gestures.travelled(by: left, at: after(1_100))
    #expect(gestures.edgeSwipeMoved(cancelled: false).isEmpty)
  }

  @Test("a third finger ends two fingers' pan of the picture, and a second never ends anything of one's")
  func picturePanEnds() {
    var gestures = FingerGestures()
    #expect(gestures.landed(at: after(0)).isEmpty)
    #expect(gestures.landed(at: after(10)).isEmpty)
    #expect(gestures.landed(at: after(400)) == [.pictureScrollEnded])
  }

  @Test("two fingers that pan the picture before they spread zoom nothing until every finger lifts")
  func picturePanNeverPinches() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(0))
    gestures.paired(middle: .zero, spread: 100, at: after(0), scrolls: true)
    gestures.travelled(by: left, at: after(80))
    gestures.picturePanned()
    gestures.paired(middle: .zero, spread: 140, at: after(80), scrolls: true)
    let pinches = gestures.pinches(controlling: true)
    #expect(!pinches)
    gestures.lifted(at: after(300))
    gestures.lifted(at: after(300))
    _ = gestures.landed(at: after(1_000))
    _ = gestures.landed(at: after(1_000))
    gestures.paired(middle: .zero, spread: 100, at: after(1_000), scrolls: true)
    gestures.travelled(by: .zero, at: after(1_080))
    gestures.paired(middle: .zero, spread: 140, at: after(1_080), scrolls: true)
    let later = gestures.pinches(controlling: true)
    #expect(later)
  }

  @Test("a finger landing beside a hold's drag lets its button up, and a hold of fewer than were down never presses")
  func holds() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    let pressed = gestures.holdPressed(1)
    #expect(pressed)
    #expect(gestures.landed(at: after(600)) == [.holdEnded])
    let late = gestures.holdPressed(1)
    #expect(!late)
  }

  @Test(
    "a tap is read as the count its fingers reached, however far apart they landed, and never as a smaller count's",
    arguments: [[0], [0, 25], [0, 17, 40]]
  )
  func taps(landings: [Int]) {
    var gestures = FingerGestures()
    for landing in landings {
      _ = gestures.landed(at: after(landing))
      for fingers in 1...3 {
        #expect(!gestures.taps(fingers))
      }
    }
    for _ in landings {
      gestures.lifted(at: after(90))
    }
    for fingers in 1...3 {
      #expect(gestures.taps(fingers) == (fingers == landings.count))
    }
  }

  @Test("two fingers from the right edge swipe for Notification Center once the count has settled")
  func notificationCenter() {
    var gestures = FingerGestures()
    let far = CGPoint(x: -70, y: 0)
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.twoBegan(rightEdge: true)
    gestures.travelled(by: far, at: after(30))
    #expect(gestures.twoMoved(by: far).isEmpty)
    gestures.travelled(by: far, at: after(60))
    let steps = gestures.twoMoved(by: far)
    #expect(steps == [.two(.swipeBegan), .two(.swipeMoved(CGPoint(x: -140, y: 0)))])
    #expect(actions(of: steps) == [.notificationCenter])
  }

  @Test("while watching a pinch zooms from the fingers' first spread, with no wait for their count")
  func watchingPinchAtOnce() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.twoBegan(rightEdge: false)
    let pinches = gestures.pinches(controlling: false)
    #expect(pinches)
  }

  @Test("while controlling the picture zooms once the fingers lean to a pinch, before their count has settled")
  func controllingPinchLeans() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.paired(middle: .zero, spread: 100, at: after(8), scrolls: true)
    gestures.twoBegan(rightEdge: false)
    gestures.paired(middle: .zero, spread: 102, at: after(16), scrolls: true)
    let small = gestures.pinches(controlling: true)
    #expect(!small)
    gestures.paired(middle: .zero, spread: 104, at: after(24), scrolls: true)
    let leans = gestures.pinches(controlling: true)
    #expect(leans)
    _ = gestures.landed(at: after(30))
    let passed = gestures.pinches(controlling: true)
    #expect(!passed)
  }

  @Test("while controlling, fingers that travel first zoom nothing, and a lean told a scroll gives it back")
  func controllingScrollGivesBack() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.paired(middle: .zero, spread: 100, at: after(8), scrolls: true)
    gestures.paired(middle: CGPoint(x: 0, y: 2), spread: 104, at: after(16), scrolls: true)
    let leans = gestures.pinches(controlling: true)
    #expect(leans)
    gestures.paired(middle: CGPoint(x: 0, y: 14), spread: 105, at: after(24), scrolls: true)
    let scrolls = gestures.pinches(controlling: true)
    #expect(!scrolls)
    let givesBack = gestures.givesBackPinch(controlling: true)
    #expect(givesBack)
  }

  @Test("while controlling, a zoom the fingers leaned to but never told a pinch is given back as they lift")
  func undecidedLiftGivesBack() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.paired(middle: .zero, spread: 100, at: after(8), scrolls: true)
    gestures.paired(middle: .zero, spread: 112, at: after(30), scrolls: true)
    let follows = gestures.pinchFollows(controlling: true, ends: false)
    #expect(follows)
    let kept = gestures.pinchFollows(controlling: true, ends: true)
    #expect(!kept)
    let watching = gestures.pinchFollows(controlling: false, ends: true)
    #expect(watching)
  }

  @Test("a pinch told one keeps its zoom as a third finger joins, and a pinch while watching is never given back")
  func toldPinchKept() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.paired(middle: .zero, spread: 100, at: after(8), scrolls: true)
    gestures.paired(middle: .zero, spread: 120, at: after(60), scrolls: true)
    _ = gestures.landed(at: after(70))
    let controlling = gestures.givesBackPinch(controlling: true)
    #expect(!controlling)
    let watcher = FingerGestures()
    let watching = watcher.givesBackPinch(controlling: false)
    #expect(!watching)
  }

  @Test("a gentle pinch while controlling zooms the picture within 70 ms of the fingers first moving")
  func gentlePinchStartsSoon() throws {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.paired(middle: .zero, spread: 200, at: after(8), scrolls: true)
    gestures.twoBegan(rightEdge: false)
    // Spreading half its first distance a second, the middle drifting 20 points a second, sampled at 120 a second.
    var zooms: Int?
    for frame in 1...60 where zooms == nil {
      let elapsed = Double(frame) / 120
      let time = after(8) + .seconds(elapsed)
      gestures.travelled(by: CGPoint(x: 0, y: 20.0 / 120), at: time)
      let middle = CGPoint(x: 0, y: 20 * elapsed)
      gestures.paired(middle: middle, spread: 200 * (1 + 0.5 * elapsed), at: time, scrolls: true)
      if gestures.pinches(controlling: true) {
        zooms = frame
      }
    }
    let frames = try #require(zooms)
    #expect(Double(frames - 1) / 120 < 0.07)
  }

  @Test("where two fingers scroll nothing, fingers that travel and then spread still zoom")
  func touchModePinchAfterTravel() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(0))
    gestures.paired(middle: .zero, spread: 100, at: after(0), scrolls: false)
    gestures.paired(middle: CGPoint(x: 0, y: 12), spread: 100, at: after(30), scrolls: false)
    gestures.paired(middle: CGPoint(x: 0, y: 12), spread: 130, at: after(60), scrolls: false)
    gestures.travelled(by: .zero, at: after(60))
    let pinches = gestures.pinches(controlling: true)
    #expect(pinches)
  }

  @Test("two fingers that flick and lift before their pan ends scroll what they moved, at their own lift's speed")
  func flickLiftsBeforeThePanEnds() throws {
    var gestures = FingerGestures()
    let down = CGPoint(x: 0, y: 20)
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(0))
    gestures.paired(middle: .zero, spread: 100, at: after(0), scrolls: true)
    gestures.twoBegan(rightEdge: false)
    gestures.travelled(by: down, at: after(20))
    gestures.paired(middle: down, spread: 100, at: after(20), scrolls: true)
    #expect(gestures.twoMoved(by: down).isEmpty)
    gestures.lifted(at: after(35))
    gestures.lifted(at: after(35))
    let lifted = gestures.twoLifted(cancelled: false)
    #expect(lifted.first == .two(.scroll(CGPoint(x: 0, y: 10), .began)))
    #expect(lifted.last == .two(.scroll(.zero, .ended)))
    let speed = gestures.twoSpeed()
    #expect(abs(speed.y - 20 / 0.035) < 1)
  }

  @Test("a third finger stops a pinch from zooming while watching too")
  func thirdFingerStopsWatchingPinch() {
    var gestures = FingerGestures()
    for time in [0, 8, 16] {
      _ = gestures.landed(at: after(time))
    }
    let pinches = gestures.pinches(controlling: false)
    #expect(!pinches)
  }
}
