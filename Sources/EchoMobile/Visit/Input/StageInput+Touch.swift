import CoreGraphics
import EchoWire

/// The fingers' part of the stage's input: where their gestures act, under them or at Trackpad mode's pointer, their
/// taps and holds, the pointer a finger moves, two fingers' scroll, the edge's reach and the system swipes.
extension StageInput {
  /// Where Trackpad mode's pointer is on the picture: where the Mac's pointer was last sent.
  ///
  /// - Parameter picture: The picture's size.
  /// - Returns: The point, in the picture's own points.
  func pointerPoint(in picture: CGSize) -> CGPoint {
    touch.cursor.point(in: picture)
  }

  /// Where a gesture of fingers that landed at `point` acts, but for a scroll: there in Touch mode, at the drawn
  /// pointer in Trackpad mode.
  ///
  /// - Parameters:
  ///   - point: Where the fingers landed, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: The place.
  func place(_ point: CGPoint, in picture: CGSize) -> TouchInput.Place {
    touch.place(point, in: picture)
  }

  /// A finger landed on the picture, once for each touch: a coast under way ends, as a finger on a Mac's trackpad ends
  /// one, and the stroke it lands in is a brake, whose tap clicks nothing; Trackpad mode's pointer takes the finger's
  /// speed from rest. ⌘ held on the keys row is a hold from now, for a ⌘-click, so it opens no panel of the Mac's
  /// commands, and one open closes.
  ///
  /// - Parameters:
  ///   - time: When it landed.
  ///   - stroke: What the stroke it lands in does.
  ///   - first: Whether it is the stroke's first finger.
  func fingerLanded(at time: Duration, stroke: FingerStroke = .pointer(Click.primary), first: Bool = true) {
    if pointer.isCoasting {
      send(pointer.endCoast())
      measured { $0.coastEnded(.brake, at: time) }
      braked = true
    } else if first {
      braked = false
    }
    // Over a paused picture no finger clicks or scrolls, so what it would have done isn't known.
    if !controlling {
      words.hold.acts(at: elapsed())
    }
    measure { $0.landed(stroke, at: time) }
    touch.landed(at: time)
    keys.stageTouched()
  }

  /// Fingers tapped: the pointer goes where it clicks and the button goes down and up at once, counted as a Mac counts
  /// clicks: in Touch mode where they landed, a counted tap where its row began, and in Trackpad mode at the pointer,
  /// whatever comes after it, as a finger that lands soon after may drag (``OneFinger``). While watching or covered,
  /// nothing clicks. While the trackpad's lesson is practised a tap is practice: nothing goes, it is counted with no
  /// click and leaves the keys row as it is, and fingers' tap may pass its step. Fingers' tap at Trackpad mode's
  /// pointer is felt as a trackpad's click, unless its press landed nowhere. Fingers' tap in a stroke that stopped a
  /// coast is only its brake, and clicks nothing.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire: 0 for one finger, 1 for two.
  ///   - point: Where they landed, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When.
  ///   - fingers: Whether fingers tapped, rather than the Pencil's squeeze, which passes no step of the lesson.
  ///   - corner: Whether one finger tapped in the pad's corner, which the lesson counts as itself.
  /// - Returns: Where it clicked; nil while watching or covered, and when its press landed nowhere.
  @discardableResult
  func tap(
    _ button: UInt8,
    at point: CGPoint,
    in picture: CGSize,
    time: Duration,
    fingers: Bool = true,
    corner: Bool = false
  ) -> TouchInput.Place? {
    guard !(fingers && braked) else {
      return nil
    }
    let place = touch.place(point, in: picture)
    switch clickBegins(at: place.point, in: picture, by: .touch) {
    case .watching:
      return nil
    case .picksApp:
      break
    case .goes where practising:
      if fingers {
        let tap: TrackpadLesson.Tap = corner ? .corner : button == Click.primary ? .one : .two
        practised { $0.tapped(tap, at: $1) }
      }
    case .goes:
      decided(.tap, at: time)
      let row = pointer.row
      var pressed = false
      for message in pointer.tap(button, at: place.point, in: picture, time: time, reach: touch.reach) {
        let landed = send(message)
        if case .click(let click) = message, click.down {
          pressed = landed
        }
      }
      keys.row { $0.use(held: $1) }
      // A press that landed nowhere clicked nothing: it counts in no row, so the next tap starts its own, and arms no
      // drag.
      guard pressed else {
        pointer.row = row
        return nil
      }
      clicked(button, at: place.point, in: picture)
    }
    if fingers, case .pointer = place {
      haptics.feel(button == Click.primary ? .click : .secondaryClick)
    }
    return place
  }

  /// A hold pressed: its button goes down where the finger is in Touch mode, at the pointer in Trackpad mode. One
  /// finger's, the primary button's, is felt as a grab, only where it pressed: not where it picked an app in the Mac's
  /// switcher.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the finger is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When.
  /// - Returns: Where it went down; nil while watching or covered.
  @discardableResult
  func holdPressed(_ button: UInt8, at point: CGPoint, in picture: CGSize, time: Duration) -> TouchInput.Place? {
    let place = touch.place(point, in: picture)
    let start = press(button, at: place.point, in: picture, time: time, by: .touch, reach: touch.reach)
    guard start != .watching else {
      return nil
    }
    if button == Click.primary, start == .goes {
      haptics.feel(.grab)
      decided(.press, at: time)
    }
    return place
  }

  /// The finger holding moved: in Touch mode the pointer follows it, its button held; in Trackpad mode it moves the
  /// pointer by its travel.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points.
  ///   - finger: How it moved.
  ///   - picture: The picture's size.
  /// - Returns: Where the pointer is now.
  @discardableResult
  func holdMoved(to point: CGPoint, as finger: FingerMove, in picture: CGSize) -> TouchInput.Place {
    switch touch.place(point, in: picture) {
    case .finger(let point):
      move(to: point, in: picture, by: .touch)
      return .finger(point)
    case .pointer:
      return .pointer(pointerMoved(finger, in: picture))
    }
  }

  /// The finger holding lifted, or its hold ended: the button comes up where the Mac's pointer was last sent, however
  /// fingers point by then, and wherever a finger that joined it moved the hold's middle. One finger's is felt as a
  /// drop, where it came up and the person made it.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - picture: The picture's size.
  ///   - felt: Whether the person made the drop, which is felt; a drop cut short is silent.
  func holdLifted(_ button: UInt8, in picture: CGSize, felt: Bool = true) {
    let up = release(button, at: touch.cursor.point(in: picture), in: picture)
    if button == Click.primary, up, felt {
      haptics.feel(.drop)
    }
  }

  /// The Pencil's squeeze began: whether it clicks is settled now, as a click's is as it is pressed, so one begun
  /// while watching never clicks once control begins.
  func squeezeBegan() {
    squeezeGoes = controlling
  }

  /// The Pencil's squeeze ended: whether it may click, as settled as it began, and no longer once control stopped
  /// meanwhile; one told only as it ends is settled as a tap is.
  ///
  /// - Returns: Whether it may click.
  func squeezeEnded() -> Bool {
    defer { squeezeGoes = nil }
    return squeezeGoes ?? true
  }

  /// A touch landed on a control over the picture, the zoom hint or the map: a coast under way ends, as a finger
  /// landing ends one, and the taps and clicks before it count with none after, so the next tap never clicks twice
  /// from wherever the control moved the view.
  func controlTouched() {
    if pointer.isCoasting {
      send(pointer.endCoast())
    }
    pointer.startOver()
  }

  /// The picture glided under Trackpad mode's pointer, which stays where it is on the glass: it is over another point
  /// of the picture now, where the Mac's pointer goes.
  ///
  /// - Parameters:
  ///   - point: The point of the picture under it now, in the picture's own points.
  ///   - picture: The picture's size.
  func pointerGlided(to point: CGPoint, in picture: CGSize) {
    touch.cursor.put(at: point, in: picture)
    send(pointer.move(to: point, in: picture))
  }

  /// A finger on the picture in Trackpad mode, where a pad stands under it in an upright roomy room, puts the pointer
  /// under it and clicks nothing: the eye aims, and the pad refines and clicks; the clicks' row starts over. It is
  /// felt once in the stroke, not as the finger moves on.
  ///
  /// - Parameters:
  ///   - point: Where the finger is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: Where the pointer is now; nil while watching.
  @discardableResult
  func pointerPlaced(at point: CGPoint, in picture: CGSize) -> CGPoint? {
    note(.touch)
    guard controlling else {
      return nil
    }
    touch.cursor.put(at: point, in: picture)
    pointer.startOver()
    send(pointer.move(to: point, in: picture))
    haptics.feel(.place)
    return touch.cursor.point(in: picture)
  }

  /// Fingers on the glass scrolled, as far on the Mac as they moved over the picture: Touch mode's one finger, and
  /// Trackpad mode's two. As they begin the pointer goes where the scroll acts
  /// (``TouchInput/scrollPlace(_:holding:in:)``), and stays there; while the lesson is practised it doesn't move.
  ///
  /// - Parameters:
  ///   - translation: Their movement since the last, in the stage's points.
  ///   - point: Where two fingers landed, or where Touch mode's one finger is, in the picture's own points; nil off
  ///     the picture, as on the pad under it. Read only as the scroll begins.
  ///   - picture: The picture's size on the stage.
  ///   - reach: The size the travel is scaled to the Mac by, where not the picture's: Trackpad mode's two fingers
  ///     scroll as far as over the picture at Fit, zoomed or not, as a Mac's own trackpad does whatever the zoom.
  ///   - display: The shown display's size in the Mac's points.
  ///   - phase: Where the gesture is.
  func touchScroll(
    _ translation: CGPoint,
    at point: CGPoint?,
    picture: CGSize,
    reach: CGSize? = nil,
    display: CGSize,
    phase: ScrollPhase
  ) {
    guard controlling else {
      return
    }
    if phase == .began {
      note(.touch)
      if !practisesScroll() {
        keys.row { $0.interrupt(held: $1) }
      }
      touch.beforeScroll = touch.cursor
      tellPointer(touch.scrollPlace(point, holding: pointer.holds, in: picture), in: picture)
    }
    for message in pointer.touchScroll(translation, picture: reach ?? picture, display: display, phase: phase) {
      send(message)
    }
    practised { $0.scrolled(by: hypot(translation.x, translation.y), at: $1) }
    if phase == .ended || phase == .cancelled, !scrollIsPractice {
      keys.row { $0.use(held: $1) }
    }
  }

  /// Trackpad mode's fingers weren't to scroll: the pointer goes back to where it was as the scroll began, so the next
  /// tap clicks there.
  ///
  /// - Parameter picture: The picture's size.
  /// - Returns: Where the pointer is now; nil where it hadn't moved.
  func scrollUnmeant(in picture: CGSize) -> CGPoint? {
    guard controlling, touch.mode == .trackpad, let before = touch.beforeScroll?.point(in: picture),
      before != pointerPoint(in: picture)
    else {
      return nil
    }
    send(pointer.move(to: before, in: picture))
    return before
  }

  /// Fingers lifted from a scroll: whether it coasts, at the speed they had over the picture, as the stage's
  /// refreshes then step it; never one whose beginning landed nowhere.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in the stage's points a second.
  ///   - picture: The picture's size on the stage.
  ///   - display: The shown display's size in the Mac's points.
  ///   - now: When, on the refreshes' clock.
  /// - Returns: Whether it coasts.
  func touchLift(_ velocity: CGPoint, picture: CGSize, display: CGSize, at now: Duration) -> Bool {
    controlling && !scrollRefused && pointer.touchLift(velocity, picture: picture, display: display, at: now)
  }

  /// A finger swiped in from an edge of the picture: the Mac's pointer goes to that edge of its display, with no
  /// click, so the Mac shows its hidden Dock or menu bar, felt once in the stroke.
  ///
  /// - Parameters:
  ///   - point: The edge's point, in the picture's own points (``EdgeReach``).
  ///   - picture: The picture's size.
  /// - Returns: The edge's point, where the pointer went; nil while watching.
  @discardableResult
  func reachEdge(_ point: CGPoint, in picture: CGSize) -> CGPoint? {
    note(.touch)
    guard controlling else {
      return nil
    }
    send(pointer.move(to: point, in: picture))
    haptics.feel(.edgeReached)
    return point
  }

  /// Three fingers tapped: Look Up, at their middle in Touch mode, where the pointer goes first, and at the pointer in
  /// Trackpad mode; while the trackpad's lesson is practised, nothing.
  ///
  /// - Parameters:
  ///   - middle: Their middle, in the picture's own points.
  ///   - picture: The picture's size.
  func lookUp(at middle: CGPoint, in picture: CGSize) {
    note(.touch)
    guard controlling else {
      return
    }
    guard !practising else {
      return
    }
    tellPointer(touch.place(middle, in: picture), in: picture)
    systemAction(.lookUp)
  }

  // Where fingers' gesture acts, the Mac's pointer goes first: to the fingers, or to the drawn pointer, and there only
  // when the Mac wasn't told yet where it is, as at a session's start, on a display switched to or after files were
  // dropped elsewhere. While the lesson is practised nothing goes.
  private func tellPointer(_ place: TouchInput.Place, in picture: CGSize) {
    guard !practising else {
      return
    }
    switch place {
    case .finger(let point):
      send(pointer.move(to: point, in: picture))
    case .pointer(let drawn) where !touch.pointerTold:
      send(pointer.move(to: drawn, in: picture))
    case .pointer:
      break
    }
  }

  /// Fingers began a system swipe.
  ///
  /// - Parameter fingers: Which fingers make it.
  func swipeBegan(_ fingers: SystemSwipe.Fingers) {
    note(.touch)
    touch.swipe.began(fingers)
  }

  /// The swiping fingers moved: once the swipe's direction is decided, its action goes, once, felt as it goes; while
  /// the trackpad's lesson is practised one on the glass is practice, and none goes.
  ///
  /// - Parameters:
  ///   - travel: Their middle's travel since they landed, in the window's points.
  ///   - input: What they swipe on: the glass unless said, or a trackpad.
  func swipeMoved(by travel: CGPoint, of input: LastInput = .touch) {
    if let action = touch.swipe.moved(by: travel), !practises(input) {
      systemAction(action)
      haptics.feel(.systemSwipe)
    }
  }

  /// The swiping fingers lifted, or their pan was cancelled.
  func swipeEnded() {
    touch.swipe.ended()
  }

  /// One finger moved Trackpad mode's pointer, by its travel, farther when it is fast; a button held goes with it.
  ///
  /// - Parameters:
  ///   - finger: How it moved since the last.
  ///   - picture: The picture's size on the glass.
  /// - Returns: Where the pointer is now, in the picture's own points.
  @discardableResult
  func pointerMoved(_ finger: FingerMove, in picture: CGSize) -> CGPoint {
    note(.touch)
    let point = touch.cursor.move(finger, in: picture)
    send(pointer.move(to: point, in: picture))
    measure {
      $0.moved(by: hypot(finger.travel.x, finger.travel.y), at: finger.time)
      $0.sent(at: finger.time)
    }
    let holding: TrackpadLesson.Holding =
      if !pointer.holds {
        .nothing
      } else if !pointer.holdsOnly(Click.primary) {
        .other
      } else {
        switch padDrag.press {
        case .drag: .drag
        case .regrip: .regrip
        case .hold, nil: .press
        }
      }
    practised { $0.moved(by: hypot(finger.travel.x, finger.travel.y), holding: holding, at: $1) }
    return point
  }
}
