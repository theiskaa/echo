#if os(iOS)
  import EchoFront
  import EchoUI
  import UIKit

  /// What follows control starting or stopping and the way fingers point: the gestures the stage takes, and what is let
  /// go.
  extension StageView {
    /// Whether the scroll view scrolls by itself: at 100%, but while the person controls the Mac, whose own scrolls
    /// the pointer's and fingers' are then, only to two fingers in Touch mode, and not while the Pencil is down.
    /// While controlling it takes fingers alone, so a trackpad's or wheel's scroll goes to the Mac.
    func scrollsItself() {
      let zoomed = pane.map { StageRules.zoomed($0.zoom, shape: $0.shape) } ?? false
      let controlling = pane?.input.controlling == true
      let mode = pane?.input.touchMode ?? .touch
      scroller.isScrollEnabled = StageRules.scrollsItself(
        zoomed: zoomed,
        controlling: controlling,
        mode: mode,
        pencilDown: gestures.pencilDown
      )
      scroller.bounces = !fills
      let pan = scroller.panGestureRecognizer
      pan.allowedScrollTypesMask = controlling ? [] : .all
      pan.allowedTouchTypes = controlling ? StageGestures.fingerTouches : Self.anyTouch
      let fingers = StageRules.panFingers(controlling: controlling)
      pan.minimumNumberOfTouches = fingers.lowerBound
      pan.maximumNumberOfTouches = fingers.upperBound
    }

    /// The input's changes the stage follows: control starting or stopping, which also stands the card again as a
    /// zoomed picture keeps the trackpad under it or not, the keys taken or not, the on-screen keyboard asked for or
    /// not, and a let go, which cuts short what the stage has under way.
    func follow(_ input: StageInput?) {
      let follower = StageFollower(
        controlChanged: { [weak self] _ in
          self?.apply(self?.pane?.input.touchMode ?? .touch)
          self?.pane?.restand()
        },
        keysChanged: { [weak self] in self?.askForKeys() },
        letGo: { [weak self] in self?.stopAll() },
        cut: { [weak self] in self?.cutGestures() },
        typedChanged: { [weak self] in
          // Unstructured: the keyboard is told once the call it may be in has returned, never inside it; it reads the
          // text as it stands then.
          Task {
            self?.typer.reread()
          }
        },
        padHeld: { [weak self] in self?.showHeld() }
      )
      input?.follow(for: self, follower)
    }

    // Everything the stage has under way stops: what its gestures have under way is cut short, the drawn pointer
    // hides and no edge of the map shows a push.
    private func stopAll() {
      cutGestures()
      marks.showPointer(at: nil)
      pointerPush.way = .zero
      map.pushes(.zero)
    }

    // A press, a pinch or a finger's gesture in progress is cut short, the pad's stroke with its wake, a coast or glide
    // ends, and the loupe goes.
    private func cutGestures() {
      gestures.cutShort()
      cutPad()
      heldButton = nil
      coaster.stop()
      endGlide()
      gliding = EdgeGlide()
      marks.hideLoupe()
      holdMark.fade()
      fingers = StageFingers()
    }

    /// The fingers' gestures and the scroll view as fingers point and control stands, set again only as either changes;
    /// the drawn pointer goes in Touch mode and while watching. A change of how fingers point while controlling lets go
    /// of a button a finger holds by the way it was pressed, before the gestures change under it.
    func apply(_ mode: TouchMode) {
      let controlling = pane?.input.controlling == true
      if controlling, let was = gestures.mode, was != mode {
        pane?.input.letGoOfPointer(in: canvas.bounds.size)
      }
      guard gestures.apply(mode, controlling: controlling) else {
        return
      }
      if mode == .touch || !controlling {
        marks.showPointer(at: nil)
      } else if let input = pane?.input {
        // Trackpad mode's pointer shows as control begins, where the first tap will click.
        marks.showPointer(at: input.pointerPoint(in: canvas.bounds.size))
      }
      keepPointerInSight()
      watchFingers()
      scrollsItself()
    }

    // Every kind of touch, as a scroll view's pan takes them unless told.
    private static let anyTouch = [UITouch.TouchType.direct, .indirect, .pencil, .indirectPointer]
      .map { NSNumber(value: $0.rawValue) }
  }
#endif
