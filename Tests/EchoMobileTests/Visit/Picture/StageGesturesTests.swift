#if os(iOS)
  import Testing
  import UIKit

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
      gestures.fingers(.hold, on: view, target: view, action: #selector(UIView.layoutIfNeeded))
      gestures.fingers(.twoFingerHold, on: view, target: view, action: #selector(UIView.layoutIfNeeded))
      let holds = view.gestureRecognizers?.compactMap { $0 as? UILongPressGestureRecognizer } ?? []
      #expect(gestures.apply(.touch, controlling: true))
      let waits = [StageGesture.touchHoldTime, StageGesture.holdTime].map { $0 / .seconds(1) }
      #expect(holds.map(\.minimumPressDuration) == waits)
    }
  }
#endif
