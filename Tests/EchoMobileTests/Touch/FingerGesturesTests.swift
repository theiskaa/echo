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
  // three then move `frames` touch frames by `step` each and lift. The two fingers' pan and pinch report all along.
  private func staggeredSwipe(by step: CGPoint, stagger: Int, frames: Int = 10) -> [Step] {
    var gestures = FingerGestures()
    var steps = gestures.landed(at: after(0)) + gestures.landed(at: after(0))
    gestures.twoBegan(rightEdge: false)
    if stagger > 0 {
      gestures.travelled(by: step, at: after(stagger / 2))
      steps += gestures.twoMoved(by: step)
    }
    steps += gestures.landed(at: after(stagger))
    for frame in 1...frames {
      gestures.travelled(by: step, at: after(stagger + 16 * frame))
      steps += gestures.twoMoved(by: step)
      let pinches = gestures.pinched(1.3, controlling: true)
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

  @Test("two fingers alone scroll once the count has settled, their first step all they moved meanwhile")
  func twoScrollAfterTheSettle() {
    var gestures = FingerGestures()
    let down = CGPoint(x: 0, y: 14)
    _ = gestures.landed(at: after(0))
    #expect(gestures.landed(at: after(10)).isEmpty)
    gestures.twoBegan(rightEdge: false)
    gestures.travelled(by: down, at: after(26))
    #expect(gestures.twoMoved(by: down).isEmpty)
    gestures.travelled(by: down, at: after(42))
    #expect(gestures.twoMoved(by: down).isEmpty)
    gestures.travelled(by: down, at: after(60))
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(CGPoint(x: 0, y: 42), .began))])
    gestures.travelled(by: down, at: after(76))
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(down, .changed))])
    gestures.lifted(at: after(300))
    gestures.lifted(at: after(300))
    #expect(gestures.twoLifted(cancelled: false) == [.two(.scroll(.zero, .ended))])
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
    gestures.twoBegan(rightEdge: false)
    gestures.travelled(by: down, at: after(60))
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(down, .began))])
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
    let pinches = gestures.pinched(1.5, controlling: true)
    #expect(!pinches)
    gestures.lifted(at: after(150))
    #expect(gestures.twoLifted(cancelled: false).isEmpty)
    #expect(gestures.pointerPanned(by: left, at: after(136)).isEmpty)
    gestures.lifted(at: after(170))
    #expect(gestures.pointerPanEnded(by: .zero, cancelled: false, at: after(170)).isEmpty)
    #expect(!gestures.taps(1))
    #expect(!gestures.taps(2))
  }

  @Test("in Trackpad mode a second finger landing ends the first's move of the pointer, and the two scroll")
  func pointerThenScroll() {
    var gestures = FingerGestures()
    let down = CGPoint(x: 0, y: 12)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: down, at: after(20))
    #expect(gestures.pointerPanned(by: down, at: after(20)).isEmpty)
    gestures.travelled(by: down, at: after(52))
    #expect(
      gestures.pointerPanned(by: down, at: after(52)) == [.pointerBegan(CGPoint(x: 0, y: 24 - StageGesture.tapSlack))]
    )
    #expect(gestures.pointerPanned(by: down, at: after(52)) == [.pointerMoved(down)])
    #expect(gestures.landed(at: after(300)) == [.pointerEnded])
    gestures.twoBegan(rightEdge: false)
    gestures.travelled(by: down, at: after(316))
    #expect(gestures.pointerPanned(by: down, at: after(316)).isEmpty)
    #expect(gestures.twoMoved(by: down).isEmpty)
    gestures.travelled(by: down, at: after(350))
    #expect(gestures.twoMoved(by: down) == [.two(.scroll(CGPoint(x: 0, y: 24), .began))])
    #expect(gestures.pointerPanEnded(by: .zero, cancelled: false, at: after(360)).isEmpty)
  }

  @Test("a stroke whose last callback carries movement ends where the finger lifted")
  func liftCarriesMovement() {
    var gestures = FingerGestures()
    let far = CGPoint(x: 30, y: 0)
    let last = CGPoint(x: 7, y: -2)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: far, at: after(60))
    #expect(
      gestures.pointerPanned(by: far, at: after(60)) == [.pointerBegan(CGPoint(x: 30 - StageGesture.tapSlack, y: 0))]
    )
    gestures.travelled(by: last, at: after(80))
    gestures.lifted(at: after(80))
    #expect(
      gestures.pointerPanEnded(by: last, cancelled: false, at: after(80)) == [.pointerMoved(last), .pointerEnded]
    )
  }

  @Test("a second finger landing inside the settle time drops what the first moved, so the pointer never moves")
  func pointerDropped() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: left, at: after(10))
    #expect(gestures.pointerPanned(by: left, at: after(10)).isEmpty)
    #expect(gestures.landed(at: after(17)).isEmpty)
    gestures.travelled(by: left, at: after(100))
    #expect(gestures.pointerPanned(by: left, at: after(100)).isEmpty)
    gestures.lifted(at: after(200))
    gestures.lifted(at: after(200))
    #expect(gestures.pointerPanEnded(by: .zero, cancelled: false, at: after(200)).isEmpty)
  }

  @Test("one finger that moved the pointer and lifted before the count settled moves it by all it went past the slack")
  func quickPointerMove() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: left, at: after(16))
    #expect(gestures.pointerPanned(by: left, at: after(16)).isEmpty)
    gestures.lifted(at: after(30))
    let past = CGPoint(x: left.x + StageGesture.tapSlack, y: 0)
    #expect(
      gestures.pointerPanEnded(by: .zero, cancelled: false, at: after(30)) == [.pointerBegan(past), .pointerEnded]
    )
  }

  @Test("in Trackpad mode a finger that slid less than a tap's slack never moves the pointer, and lifting soon taps")
  func slidTap() {
    var gestures = FingerGestures()
    let nudge = CGPoint(x: 4, y: 3)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: nudge, at: after(60))
    #expect(gestures.pointerPanned(by: nudge, at: after(60)).isEmpty)
    #expect(gestures.pointerPanned(by: nudge, at: after(60)).isEmpty)
    gestures.lifted(at: after(120))
    #expect(gestures.pointerPanEnded(by: .zero, cancelled: false, at: after(120)) == [.pointerTapped])
  }

  @Test("a short nudge slower than a tap moves the pointer by all it travelled as it lifts, and clicks nothing")
  func slowNudge() {
    var gestures = FingerGestures()
    let nudge = CGPoint(x: 6, y: 0)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: nudge, at: after(60))
    #expect(gestures.pointerPanned(by: nudge, at: after(60)).isEmpty)
    gestures.lifted(at: after(300))
    #expect(
      gestures.pointerPanEnded(by: .zero, cancelled: false, at: after(300)) == [.pointerBegan(nudge), .pointerEnded]
    )
  }

  @Test("a finger still short of the slack once a tap's time has passed moves the pointer by all it travelled")
  func slowNudgeMoves() {
    var gestures = FingerGestures()
    let nudge = CGPoint(x: 3, y: 0)
    _ = gestures.landed(at: after(0))
    gestures.travelled(by: nudge, at: after(100))
    #expect(gestures.pointerPanned(by: nudge, at: after(100)).isEmpty)
    gestures.travelled(by: nudge, at: after(260))
    #expect(gestures.pointerPanned(by: nudge, at: after(260)) == [.pointerBegan(CGPoint(x: 6, y: 0))])
    #expect(gestures.pointerPanned(by: nudge, at: after(270)) == [.pointerMoved(nudge)])
  }

  @Test("once a tap's time has passed a finger's first move moves the pointer by all of it, however far it went")
  func lateMoveIsWhole() {
    for length in stride(from: 1 as CGFloat, through: 30, by: 1) {
      var gestures = FingerGestures()
      let move = CGPoint(x: length, y: 0)
      _ = gestures.landed(at: after(0))
      gestures.travelled(by: move, at: after(300))
      #expect(gestures.pointerPanned(by: move, at: after(300)) == [.pointerBegan(move)])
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
    gestures.travelled(by: left, at: after(80))
    gestures.picturePanned()
    let pinches = gestures.pinched(1.4, controlling: true)
    #expect(!pinches)
    gestures.lifted(at: after(300))
    gestures.lifted(at: after(300))
    _ = gestures.landed(at: after(1_000))
    _ = gestures.landed(at: after(1_000))
    gestures.travelled(by: .zero, at: after(1_080))
    let later = gestures.pinched(1.4, controlling: true)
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
    let pinches = gestures.pinched(1.02, controlling: false)
    #expect(pinches)
  }

  @Test("while controlling a pinch waits for the count to settle at two and for the fingers to spread")
  func controllingPinchWaits() {
    var gestures = FingerGestures()
    _ = gestures.landed(at: after(0))
    _ = gestures.landed(at: after(8))
    gestures.twoBegan(rightEdge: false)
    let early = gestures.pinched(1.3, controlling: true)
    #expect(!early)
    gestures.travelled(by: .zero, at: after(80))
    let small = gestures.pinched(1.02, controlling: true)
    #expect(!small)
    let spread = gestures.pinched(1.3, controlling: true)
    #expect(spread)
  }

  @Test("a third finger stops a pinch from zooming while watching too")
  func thirdFingerStopsWatchingPinch() {
    var gestures = FingerGestures()
    for time in [0, 8, 16] {
      _ = gestures.landed(at: after(time))
    }
    let pinches = gestures.pinched(1.3, controlling: false)
    #expect(!pinches)
  }
}
