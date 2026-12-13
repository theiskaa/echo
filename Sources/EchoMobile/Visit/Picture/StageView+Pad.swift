#if os(iOS)
  import EchoUI
  import EchoWire
  import UIKit

  extension StageView {
    /// A first finger landed on Trackpad mode's pad, beginning its stroke: from now on its own samples decide it
    /// (``OneFinger``), told by the watch of every finger, and nothing races for it; the button's life across strokes,
    /// a drag's grace and its lock, is the input's (``PadDrag``), its one wake the stage's.
    ///
    /// - Parameters:
    ///   - touch: Its touch.
    ///   - stroke: What its stroke does, as it landed.
    func padLanded(_ touch: UITouch, stroke: FingerStroke) {
      guard let input = pane?.input, input.roomIsTrackpad else {
        return
      }
      let here = touch.location(in: self)
      fingers.lead = ObjectIdentifier(touch)
      fingers.leadPoint = here
      let sample = FingerSample(point: here, time: .seconds(touch.timestamp))
      show(input.padLanded(sample, stroke: stroke, locks: pane?.dragLock() == true, in: canvas.bounds.size))
      wakePad()
    }

    /// Another finger joined the pad's: its stroke ends, and nothing of it goes that hadn't.
    ///
    /// - Parameter time: When, on the touches' clock.
    func padJoined(at time: Duration) {
      guard fingers.lead != nil, let input = pane?.input else {
        return
      }
      fingers.lead = nil
      show(input.padJoined(in: padTravel, at: time))
      wakePad()
    }

    /// A finger moved: the pad's stroke is told each of its places, if it leads one.
    ///
    /// - Parameters:
    ///   - touch: The finger's touch.
    ///   - samples: Its places since the last.
    func padSampled(_ touch: ObjectIdentifier, _ samples: [FingerSample]) {
      guard touch == fingers.lead, let input = pane?.input, let last = samples.last else {
        return
      }
      fingers.leadPoint = last.point
      show(input.padMoved(samples, in: padTravel))
      wakePad()
    }

    /// A finger lifted, or its touch was cancelled: the pad's stroke ends, if it led one.
    ///
    /// - Parameters:
    ///   - touch: The finger's touch.
    ///   - sample: Where and when it lifted.
    ///   - cancelled: Whether it was cancelled.
    func padEnded(_ touch: ObjectIdentifier, _ sample: FingerSample, cancelled: Bool) {
      guard touch == fingers.lead, let input = pane?.input else {
        return
      }
      fingers.lead = nil
      fingers.leadPoint = sample.point
      show(input.padLifted(sample, cancelled: cancelled, in: padTravel))
      wakePad()
    }

    /// The pad's stroke is cut short, as the fingers' gestures are: its wake goes, a button its hold held comes up,
    /// and nothing more of it goes.
    func cutPad() {
      padWake?.cancel()
      padWake = nil
      fingers.lead = nil
      pane?.input.padCut(in: canvas.bounds.size)
    }

    /// The view moved under the fingers by the map or VoiceOver: every button held comes up, and the pad's stroke and
    /// its wake go, its drawn pointer back where the Mac has it.
    func padViewMoved() {
      padWake?.cancel()
      padWake = nil
      fingers.lead = nil
      guard let input = pane?.input else {
        return
      }
      input.viewMoved(in: canvas.bounds.size)
      if marks.showsPointer {
        marks.showPointer(at: input.pointerPoint(in: canvas.bounds.size))
      }
    }

    // The one wake the pad's stroke waits on, set again for its deadline, or none.
    private func wakePad() {
      padWake?.cancel()
      padWake = nil
      guard let deadline = pane?.input.padDeadline else {
        return
      }
      let wait = deadline - .seconds(CACurrentMediaTime())
      // Unstructured: the wake outlives this call and is the stage's one, cancelled as the stroke moves on or is cut.
      padWake = Task { [weak self] in
        try? await Task.sleep(for: max(.zero, wait))
        guard !Task.isCancelled, let self, let input = self.pane?.input else {
          return
        }
        self.padWake = nil
        self.show(input.padWoke(at: .seconds(CACurrentMediaTime()), in: self.padTravel))
        self.wakePad()
      }
    }

    // What the pad's stroke did shows: the drawn pointer where it is, a click's dip, a press's tint, and the end.
    private func show(_ signs: [PadSign]) {
      let size = canvas.bounds.size
      for sign in signs {
        switch sign {
        case .pointer(let point):
          showPointer(at: point)
        case .place:
          place(at: convert(fingers.leadPoint, to: canvas))
        case .clicked(let point, let corner):
          marks.showPointer(at: point)
          pane?.padPressed()
          pane?.place(point, in: size)
          if corner {
            cornerShown()
          }
        case .pressed(let point):
          fingers.held = Click.primary
          fingerWatch?.placeAgain()
          marks.showPointer(at: point)
          pane?.place(point, in: size)
        case .released:
          fingers.held = nil
          fingerWatch?.placeAgain()
        case .ended:
          followFinger(nil)
          pushEnded()
        case .holdOff:
          gestures.holdOff()
        }
      }
    }

    // A tap in the pad's corner shows on the corner, and counts as the corner used.
    private func cornerShown() {
      if let pad {
        marks.pad.cornerTapped(at: fingers.leadPoint, places: padPlaces(pad), pad: pad)
      }
      pane?.usedPlace(.corner)
    }

    // The room the pad's finger moves the pointer in, as the stage stands now.
    private var padTravel: PadTravel {
      PadTravel(
        picture: canvas.bounds.size,
        display: display,
        width: pad?.width ?? bounds.width,
        tracking: pane?.trackingSpeed() ?? .standard
      )
    }
  }
#endif
