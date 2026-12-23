#if os(iOS)
  import Testing
  import UIKit
  import UIKit.UIGestureRecognizerSubclass

  @testable import EchoMobile

  @MainActor
  struct StageGesturesTests {
    @Test("control starting or stopping, or the way fingers point changing, cuts a secondary click under way short")
    func controlCutsClicks() {
      let gestures = StageGestures()
      let view = UIView()
      let click = CountedTap()
      gestures.click(click, on: view)
      #expect(gestures.apply(.trackpad, controlling: false))
      #expect(click.offs == 0)
      #expect(gestures.apply(.trackpad, controlling: true))
      #expect(click.offs == 1)
      #expect(click.isEnabled)
      #expect(gestures.apply(.touch, controlling: true))
      #expect(click.offs == 2)
      #expect(click.isEnabled)
      #expect(!gestures.apply(.touch, controlling: true))
      #expect(click.offs == 2)
      #expect(gestures.apply(.touch, controlling: false))
      #expect(click.offs == 3)
    }

    @Test("the scroll view's pan is two fingers' pan of the picture only while controlling in Touch mode")
    func picturePanKind() {
      let gestures = StageGestures()
      let pan = UIPanGestureRecognizer()
      gestures.know(picturePan: pan)
      #expect(gestures.kind(of: pan) == .pictureScroll)
      #expect(gestures.apply(.touch, controlling: true))
      #expect(gestures.kind(of: pan) == .picturePan)
      #expect(gestures.apply(.trackpad, controlling: true))
      #expect(gestures.kind(of: pan) == .pictureScroll)
      #expect(gestures.apply(.touch, controlling: false))
      #expect(gestures.kind(of: pan) == .pictureScroll)
    }

    @Test("one finger's hold waits Touch mode's time, as only Touch mode has it, and two fingers' a key's")
    func holdWaits() {
      let gestures = StageGestures()
      let view = UIView()
      gestures.fingers(.hold, on: view, action: #selector(UIView.layoutIfNeeded))
      gestures.fingers(.twoFingerHold, on: view, action: #selector(UIView.layoutIfNeeded))
      let holds = view.gestureRecognizers?.compactMap { $0 as? UILongPressGestureRecognizer } ?? []
      #expect(gestures.apply(.touch, controlling: true))
      let waits = [StageGesture.touchHoldTime, StageGesture.holdTime].map { $0 / .seconds(1) }
      #expect(holds.map(\.minimumPressDuration) == waits)
    }

    @Test("a gesture stuck after every finger lifts has every finger's gesture made anew, on and doing the same")
    func stuckGestureRenewed() async throws {
      let (gestures, view, _) = twoAndThreeFingers()
      #expect(gestures.apply(.trackpad, controlling: true))
      var renews = 0
      gestures.renewed = { renews += 1 }
      let (scroll, swipe) = try pans(on: view)
      let finger = UITouch()
      scroll.touchesBegan([finger], with: StubTouchEvent([finger]))
      gestures.fingersLifted()
      await MainActor.turn()
      let (nextScroll, nextSwipe) = try pans(on: view)
      #expect(nextScroll !== scroll)
      #expect(nextSwipe !== swipe)
      #expect(!scroll.isEnabled)
      #expect(nextScroll.isEnabled)
      #expect(gestures.kind(of: nextScroll) == .twoFingerScroll)
      #expect(renews == 1)
    }

    @Test("the gestures are made anew after iOS lost a finger, though none looks stuck")
    func lostFingerRenews() async throws {
      let (gestures, view, watch) = twoAndThreeFingers()
      #expect(gestures.apply(.trackpad, controlling: false))
      let (scroll, _) = try pans(on: view)
      watch.touchesBegan([UITouch()], with: StubTouchEvent([]))
      let next = UITouch()
      watch.touchesBegan([next], with: StubTouchEvent([next]))
      watch.touchesEnded([next], with: StubTouchEvent([next]))
      gestures.fingersLifted()
      await MainActor.turn()
      let (made, _) = try pans(on: view)
      #expect(made !== scroll)
      #expect(!made.isEnabled)
    }

    @Test("a gesture still holding a finger iOS's swipe back took is kept, and made anew if it is stuck later")
    func takenFingerKeepsGestures() async throws {
      let (gestures, view, watch) = twoAndThreeFingers()
      let (scroll, _) = try pans(on: view)
      let finger = UITouch()
      let landing = StubTouchEvent([finger])
      watch.touchesBegan([finger], with: landing)
      scroll.touchesBegan([finger], with: landing)
      watch.reset()
      gestures.fingersLifted()
      await MainActor.turn()
      #expect(try pans(on: view).scroll === scroll)
      let next = UITouch()
      watch.touchesBegan([next], with: StubTouchEvent([next]))
      watch.touchesEnded([next], with: StubTouchEvent([next]))
      gestures.fingersLifted()
      await MainActor.turn()
      #expect(try pans(on: view).scroll !== scroll)
    }

    @Test("iOS's swipe back is told from the system's other gestures only while a page stands behind")
    func swipeBackKind() throws {
      let gestures = StageGestures()
      let navigation = UINavigationController(rootViewController: UIViewController())
      let swipe = try #require(navigation.interactiveContentPopGestureRecognizer)
      let other = UIPanGestureRecognizer()
      navigation.view.addGestureRecognizer(other)
      #expect(gestures.kind(of: swipe) == .system)
      navigation.pushViewController(UIViewController(), animated: false)
      #expect(gestures.kind(of: swipe) == .swipeBack)
      #expect(gestures.kind(of: other) == .system)
    }

    @Test("a finger down isn't lost when UIKit asks who takes the next before its event lists them both")
    func askingLosesNoFinger() throws {
      let (gestures, view, watch) = twoAndThreeFingers()
      watch.lost = { Issue.record("lost") }
      let resting = UITouch()
      watch.touchesBegan([resting], with: StubTouchEvent([resting]))
      let next = UITouch()
      for gesture in view.gestureRecognizers ?? [] {
        #expect(gestures.gestureRecognizer(gesture, shouldReceive: StubTouchEvent([next])))
        #expect(gestures.gestureRecognizer(gesture, shouldReceive: next))
      }
      #expect(!watch.isEmpty)
    }

    @Test("a finger's landing is told after one iOS lost is let go of, and not while the gestures hold off")
    func landingTold() {
      let (gestures, _, watch) = twoAndThreeFingers()
      var emptyAtLanding: [Bool] = []
      gestures.landed = { [weak watch] _ in emptyAtLanding.append(watch?.isEmpty == true) }
      watch.touchesBegan([UITouch()], with: StubTouchEvent([]))
      let next = UITouch()
      watch.touchesBegan([next], with: StubTouchEvent([next]))
      #expect(emptyAtLanding == [true, true])
      gestures.holdOff()
      let held = UITouch()
      watch.touchesBegan([held], with: StubTouchEvent([next, held]))
      #expect(emptyAtLanding == [true, true])
    }

    @Test("a gesture holding a finger is kept when another is down again by the time it is looked at")
    func gestureUnderAFingerKept() async throws {
      let (gestures, view, watch) = twoAndThreeFingers()
      let (scroll, _) = try pans(on: view)
      let finger = UITouch()
      let landing = StubTouchEvent([finger])
      gestures.fingersLifted()
      watch.touchesBegan([finger], with: landing)
      scroll.touchesBegan([finger], with: landing)
      await MainActor.turn()
      #expect(try pans(on: view).scroll === scroll)
    }

    @Test("a gesture left under way is stuck though it holds no finger, and one at rest isn't")
    func underWayIsStuck() {
      #expect(StageGestures.isStuck(.twoFingerScroll, in: .changed, touches: 0))
      #expect(!StageGestures.isStuck(.twoFingerScroll, in: .possible, touches: 0))
    }

    @Test("a tap waiting for the double tap to fail isn't stuck, and one that failed holding a finger is")
    func waitingTapKept() {
      #expect(!StageGestures.isStuck(.tap, in: .possible, touches: 1))
      #expect(!StageGestures.isStuck(.tap, in: .ended, touches: 1))
      #expect(StageGestures.isStuck(.threeFingerTap, in: .failed, touches: 3))
    }

    @Test("control starting makes the fingers' gestures anew, but not under a finger, which the watch still counts")
    func controlRenews() throws {
      let (gestures, view, watch) = twoAndThreeFingers()
      #expect(gestures.apply(.trackpad, controlling: false))
      let (scroll, _) = try pans(on: view)
      #expect(gestures.apply(.trackpad, controlling: true))
      let (next, _) = try pans(on: view)
      #expect(next !== scroll)
      #expect(next.isEnabled)
      #expect(gestures.apply(.trackpad, controlling: false))
      let finger = UITouch()
      watch.touchesBegan([finger], with: StubTouchEvent([finger]))
      #expect(gestures.apply(.trackpad, controlling: true))
      #expect(try pans(on: view).scroll === next)
    }

    @Test("fingers' gestures held off take touches again once every finger lifts")
    func holdEndsWithTheLastLift() throws {
      let (gestures, view, watch) = twoAndThreeFingers()
      let (scroll, _) = try pans(on: view)
      let resting = UITouch()
      watch.touchesBegan([resting], with: StubTouchEvent([resting]))
      gestures.holdOff()
      #expect(!gestures.gestureRecognizer(scroll, shouldReceive: UITouch()))
      gestures.fingersLifted()
      #expect(gestures.gestureRecognizer(scroll, shouldReceive: UITouch()))
    }

    @Test("a hold left standing with no finger down ends as a finger lands")
    func staleHoldEndsAtALanding() throws {
      let (gestures, view, _) = twoAndThreeFingers()
      let (scroll, _) = try pans(on: view)
      gestures.holdOff()
      #expect(gestures.gestureRecognizer(scroll, shouldReceive: UITouch()))
    }

    // A stage's gestures with two fingers' scroll and three fingers' swipe on a view, which is their target, and the
    // watch of every finger, added first as the stage adds it.
    private func twoAndThreeFingers() -> (gestures: StageGestures, view: UIView, watch: FingerWatch) {
      let gestures = StageGestures()
      let view = UIView()
      let watch = FingerWatch(target: nil, action: nil)
      gestures.watch(watch, on: view)
      gestures.fingers(.twoFingerScroll, on: view, action: #selector(UIView.layoutIfNeeded))
      gestures.fingers(.threeFingerSwipe, on: view, action: #selector(UIView.layoutIfNeeded))
      return (gestures, view, watch)
    }

    // The view's two and three fingers' pans.
    private func pans(on view: UIView) throws -> (scroll: UIPanGestureRecognizer, swipe: UIPanGestureRecognizer) {
      let pans = view.gestureRecognizers?.compactMap { $0 as? UIPanGestureRecognizer } ?? []
      let scroll = try #require(pans.first { $0.minimumNumberOfTouches == 2 })
      let swipe = try #require(pans.first { $0.minimumNumberOfTouches == 3 })
      return (scroll, swipe)
    }
  }
#endif
