#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  /// Fingers' holds, and the drags they begin.
  extension StageView {
    /// A hold of one finger or two. One finger's is Touch mode's own (``TouchHold``), and presses nothing while it
    /// steps the Mac's switcher. Two fingers' secondary button goes down at the wait's end, a drag follows them, and
    /// the lift lets it up, as does another finger landing beside them.
    @objc func fingersHeld(_ hold: UILongPressGestureRecognizer) {
      guard let input = pane?.input else {
        return
      }
      let here = hold.location(in: self)
      if gestures.kind(of: hold) == .hold {
        if fingers.landing.stroke != .switcher {
          touchHeld(hold.state, at: hold.numberOfTouches > .zero ? hold.location(ofTouch: .zero, in: self) : here)
        }
        return
      }
      let size = canvas.bounds.size
      let point = convert(here, to: canvas)
      let now = Duration.seconds(CACurrentMediaTime())
      switch hold.state {
      case .began:
        guard fingers.gestures.holdPressed(StageGesture.twoFingerHold.fingers ?? 2),
          let place = input.holdPressed(Click.secondary, at: point, in: size, time: now)
        else {
          return
        }
        fingers.held = Click.secondary
        fingers.track.began(at: here, time: now)
        // The hold drags now: its light takes the drag's tint though no finger moved.
        fingerWatch?.placeAgain()
        pane?.place(place.point, in: size)
        if case .pointer(let at) = place {
          marks.showPointer(at: at)
        } else {
          marks.showPointer(at: nil)
        }
      case .changed:
        guard fingers.held != nil else {
          return
        }
        let (travel, speed) = fingers.track.moved(to: here, at: now)
        switch input.holdMoved(to: point, as: fingerMove(travel, speed: speed, at: now), in: size) {
        case .finger:
          followFinger(here)
        case .pointer(let at):
          // A held button's travel goes the pointer's own way, so a zoomed view moves only as far as the pointer
          // pushes it, and never glides the Mac's point under a still finger.
          showPointer(at: at)
        }
      case .ended, .cancelled, .failed:
        fingers.gestures.holdLifted()
        endHold(byHand: hold.state == .ended)
      default:
        break
      }
    }

    // Touch mode's hold of one finger: at the wait's end its ring is full, with a light tap felt and a word saying a
    // lift right-clicks; a move past the slack grabs where it rested, with a firm tap and the loupe, and drags; the
    // lift right-clicks or drops.
    private func touchHeld(_ state: UIGestureRecognizer.State, at here: CGPoint) {
      switch state {
      case .began:
        guard fingers.gestures.holdPressed(1), pane?.input.controlling == true else {
          holdMark.cancel()
          return
        }
        fingers.touchHold.held(at: here)
        holdMark.move(to: here)
        holdMark.full(MobileWords.holdRightClick)
        pane?.input.haptics.feel(.holdFull)
      case .changed:
        carryHold(fingers.touchHold.moved(to: here, slack: StageGesture.holdSlack))
      case .ended:
        fingers.gestures.holdLifted()
        carryHold(fingers.touchHold.lifted())
      case .cancelled, .failed:
        fingers.gestures.holdLifted()
        carryHold(fingers.touchHold.ended())
      default:
        break
      }
    }

    // Touch mode's hold's steps are carried out.
    private func carryHold(_ steps: [TouchHold.Step]) {
      guard let input = pane?.input else {
        return
      }
      let size = canvas.bounds.size
      let now = Duration.seconds(CACurrentMediaTime())
      for step in steps {
        switch step {
        case .rightClick(let at):
          holdMark.fade()
          click(Click.secondary, at: convert(at, to: canvas), ring: nil)
        case .grab(let at):
          guard let place = input.holdPressed(Click.primary, at: convert(at, to: canvas), in: size, time: now) else {
            holdMark.fade()
            continue
          }
          fingers.held = Click.primary
          fingers.track.began(at: at, time: now)
          holdMark.grabbed()
          marks.showLoupe(at: at)
          pane?.place(place.point, in: size)
        case .drag(let at):
          guard fingers.held != nil else {
            continue
          }
          let (travel, speed) = fingers.track.moved(to: at, at: now)
          holdMark.move(to: at)
          marks.moveLoupe(to: at)
          input.holdMoved(to: convert(at, to: canvas), as: fingerMove(travel, speed: speed, at: now), in: size)
          followFinger(at)
        case .drop(let byHand):
          endHold(byHand: byHand)
        case .letGo:
          holdMark.fade()
        }
      }
    }

    // Trackpad mode's pointer shows where a finger moved it, and a zoomed picture's view moves with it at a margin.
    func showPointer(at point: CGPoint) {
      marks.showPointer(at: point)
      if !push(toward: convert(point, from: canvas)) {
        followFinger(convert(point, from: canvas))
      }
    }

    /// A hold ends: a drag's button comes up where the Mac's pointer was last sent, one finger's felt as a soft tap
    /// where its lift made the drop, and its loupe and Touch mode's ring go.
    func endHold(byHand: Bool) {
      if let held = fingers.held {
        pane?.input.holdLifted(held, in: canvas.bounds.size, felt: byHand)
      }
      fingers.held = nil
      fingers.touchHold = TouchHold()
      fingers.track.ended()
      marks.hideLoupe()
      holdMark.fade()
      followFinger(nil)
      pushEnded()
    }

    // A finger's step on the stage, in the stage's room, at the tracking speed the person set.
    private func fingerMove(_ travel: CGPoint, speed: CGFloat, at time: Duration) -> FingerMove {
      FingerMove(
        travel: travel,
        speed: speed,
        time: time,
        display: display,
        room: pad?.width ?? bounds.width,
        tracking: pane?.events.trackingSpeed() ?? .standard
      )
    }
  }
#endif
