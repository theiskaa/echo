#if os(iOS)
  import Testing
  import UIKit

  @testable import EchoMobile

  @MainActor
  struct FingerWatchTests {
    @Test("a finger iOS lost counts as lifted once the finger beside it lifts")
    func lostFingerGoesWithTheNextLift() {
      let watch = FingerWatch(target: nil, action: nil)
      var lifts = 0
      watch.lifted = { _ in lifts += 1 }
      let lost = UITouch()
      let lifting = UITouch()
      watch.touchesBegan([lost, lifting], with: StubTouchEvent([lost, lifting]))
      watch.touchesEnded([lifting], with: StubTouchEvent([lifting]))
      #expect(watch.isEmpty)
      #expect(lifts == 2)
    }

    @Test("a finger still on the screen stays counted as the finger beside it lifts")
    func restingFingerStays() {
      let watch = FingerWatch(target: nil, action: nil)
      let resting = UITouch()
      let lifting = UITouch()
      watch.touchesBegan([resting, lifting], with: StubTouchEvent([resting, lifting]))
      watch.touchesEnded([lifting], with: StubTouchEvent([resting, lifting]))
      #expect(!watch.isEmpty)
    }

    @Test("a finger that lifts in the event another lands in counts as lifted then, neither cancelled nor lost")
    func liftBesideALanding() {
      let watch = FingerWatch(target: nil, action: nil)
      var cancels: [Bool] = []
      watch.ended = { _, _, cancelled in cancels.append(cancelled) }
      watch.lost = { Issue.record("lost") }
      let lifting = LiftingTouch()
      watch.touchesBegan([lifting], with: StubTouchEvent([lifting]))
      let landing = UITouch()
      watch.touchesBegan([landing], with: StubTouchEvent([lifting, landing]))
      #expect(cancels == [false])
    }

    @Test("a watch reset with a finger down lets go of it, so none stays counted, and says it was taken")
    func resetLetsGo() {
      let watch = FingerWatch(target: nil, action: nil)
      var takes = 0
      watch.taken = { takes += 1 }
      let finger = UITouch()
      watch.touchesBegan([finger], with: StubTouchEvent([finger]))
      watch.reset()
      #expect(watch.isEmpty)
      #expect(takes == 1)
      watch.reset()
      #expect(takes == 1)
    }

    // A finger whose touch says it lifted.
    private final class LiftingTouch: UITouch {
      override var phase: UITouch.Phase {
        .ended
      }
    }
  }
#endif
