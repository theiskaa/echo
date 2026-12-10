import CoreGraphics
import EchoUI
import EchoWire

/// Fingers on the picture, as the stage's gestures read them. In Touch mode a finger clicks where it lands; in Trackpad
/// mode one finger moves a pointer drawn on the picture (``TouchCursor``), and taps and holds click where that pointer
/// is. The Mac trackpad's system gestures go as the actions they stand for (``SystemSwipe``). Each gesture is a touch,
/// which is what the person last used, and the clicks go as the trackpad's do: More's tray closes, Switch Apps' ⌘ goes
/// up first, and a modifier held once is used up by a click's up or a scroll's end, never by a system action.
extension StageInput {
  /// Where Trackpad mode's pointer is on the picture.
  ///
  /// - Parameter picture: The picture's size.
  /// - Returns: The point, in the picture's own points.
  func cursorPoint(in picture: CGSize) -> CGPoint {
    cursor.point(in: picture)
  }

  /// A finger landed for Trackpad mode's pointer: whether it drags, landing soon after a tap's lift.
  ///
  /// - Parameter time: When it landed.
  /// - Returns: Whether it drags.
  func touchLands(at time: Duration) -> Bool {
    cursor.lands(at: time)
  }

  /// A finger touched the picture: a coast under way ends, as a finger on a Mac's trackpad ends one.
  func touched() {
    if pointer.isCoasting {
      send(pointer.endCoast())
    }
  }

  /// Fingers tapped: the pointer goes where it clicks and the button goes down and up at once, counted as a Mac counts
  /// clicks; in Touch mode where they landed, a counted tap where its row began, and in Trackpad mode at the pointer,
  /// whose tap arms a drag for a finger landing soon after. While watching, Control bounces.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire: 0 for one finger, 1 for two.
  ///   - point: Where they landed, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When.
  func tap(_ button: UInt8, at point: CGPoint, in picture: CGSize, time: Duration) {
    let trackpad = touchMode == .trackpad
    let place = trackpad ? cursor.point(in: picture) : point
    guard clickBegins(at: place, in: picture, by: .touch) == .goes else {
      return
    }
    let reach = trackpad ? ClickCount.pointerReach : ClickCount.fingerReach
    for message in pointer.tap(button, at: place, in: picture, time: time, reach: reach) {
      send(message)
    }
    if trackpad {
      cursor.tapped(at: time)
    }
    keys.row { $0.use(held: $1) }
  }

  /// A hold pressed, or a finger landing soon after a tap began to drag: the button goes down where the finger is in
  /// Touch mode, at the pointer in Trackpad mode. A drag a tap armed goes down as a single click, not as the tap's
  /// second, which a Mac would drag as a double click.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the finger is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When.
  ///   - armed: Whether a tap armed it.
  func holdPressed(_ button: UInt8, at point: CGPoint, in picture: CGSize, time: Duration, armed: Bool = false) {
    let trackpad = touchMode == .trackpad
    if armed {
      pointer.startOver()
    }
    let place = trackpad ? cursor.point(in: picture) : point
    let reach = trackpad ? ClickCount.pointerReach : ClickCount.fingerReach
    press(button, at: place, in: picture, time: time, by: .touch, reach: reach)
  }

  /// The finger holding moved: in Touch mode the pointer follows it, its button held; in Trackpad mode it moves the
  /// pointer by its travel.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points.
  ///   - travel: Its travel since the last, in points on the glass.
  ///   - speed: Its speed, in points a second.
  ///   - picture: The picture's size.
  func holdMoved(to point: CGPoint, by travel: CGPoint, speed: CGFloat, in picture: CGSize) {
    if touchMode == .trackpad {
      cursorMoved(by: travel, speed: speed, in: picture)
    } else {
      move(to: point, in: picture)
    }
  }

  /// The finger holding lifted, or its hold ended: the button comes up where the pointer is.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the finger is, in the picture's own points.
  ///   - picture: The picture's size.
  func holdLifted(_ button: UInt8, at point: CGPoint, in picture: CGSize) {
    release(button, at: touchMode == .trackpad ? cursor.point(in: picture) : point, in: picture)
  }

  /// One finger moved Trackpad mode's pointer, by its travel, farther when it is fast; a button held goes with it.
  ///
  /// - Parameters:
  ///   - travel: Its travel since the last, in points on the glass.
  ///   - speed: Its speed, in points a second.
  ///   - picture: The picture's size on the glass.
  func cursorMoved(by travel: CGPoint, speed: CGFloat, in picture: CGSize) {
    note(.touch)
    let point = cursor.move(by: travel, speed: speed, in: picture)
    send(pointer.move(to: point, in: picture))
  }

  /// The picture glided under Trackpad mode's pointer, which stays where it is on the glass: it is over another point
  /// of the picture now.
  ///
  /// - Parameters:
  ///   - point: The point of the picture under it now, in the picture's own points.
  ///   - picture: The picture's size.
  func cursorGlided(to point: CGPoint, in picture: CGSize) {
    cursor.put(at: point, in: picture)
    send(pointer.move(to: point, in: picture))
  }

  /// Two fingers on the glass scrolled, as far on the Mac as they moved over the picture. In Touch mode the pointer
  /// goes to their middle as they begin, so the Mac scrolls what is under them; in Trackpad mode it scrolls where the
  /// pointer is.
  ///
  /// - Parameters:
  ///   - translation: Their movement since the last, in the stage's points.
  ///   - middle: Their middle, in the picture's own points.
  ///   - picture: The picture's size on the stage.
  ///   - display: The shown display's size in the Mac's points.
  ///   - phase: Where the gesture is.
  func touchScroll(
    _ translation: CGPoint,
    at middle: CGPoint,
    picture: CGSize,
    display: CGSize,
    phase: ScrollPhase
  ) {
    guard controlling else {
      return
    }
    if phase == .began {
      note(.touch)
      closeTray()
      keys.row { $0.interrupt(held: $1) }
      if touchMode == .touch {
        send(pointer.move(to: middle, in: picture))
      }
    }
    for message in pointer.touchScroll(translation, picture: picture, display: display, phase: phase) {
      send(message)
    }
    if phase == .ended || phase == .cancelled {
      keys.row { $0.use(held: $1) }
    }
  }

  /// Two fingers lifted from a scroll: whether it coasts, at the speed they had over the picture, as the stage's
  /// refreshes then step it.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in the stage's points a second.
  ///   - picture: The picture's size on the stage.
  ///   - display: The shown display's size in the Mac's points.
  ///   - now: When, on the refreshes' clock.
  /// - Returns: Whether it coasts.
  func touchLift(_ velocity: CGPoint, picture: CGSize, display: CGSize, at now: Duration) -> Bool {
    controlling && pointer.touchLift(velocity, picture: picture, display: display, at: now)
  }

  /// A finger swiped in from an edge of the picture: the Mac's pointer goes to that edge of its display, with no
  /// click, so the Mac shows its hidden Dock or menu bar.
  ///
  /// - Parameters:
  ///   - point: The edge's point, in the picture's own points (``EdgeReach``).
  ///   - picture: The picture's size.
  func reachEdge(_ point: CGPoint, in picture: CGSize) {
    note(.touch)
    guard controlling else {
      return
    }
    closeTray()
    send(pointer.move(to: point, in: picture))
  }

  /// Three fingers tapped: Look Up, at their middle in Touch mode, where the pointer goes first, and at the pointer in
  /// Trackpad mode.
  ///
  /// - Parameters:
  ///   - middle: Their middle, in the picture's own points.
  ///   - picture: The picture's size.
  func lookUp(at middle: CGPoint, in picture: CGSize) {
    note(.touch)
    guard controlling else {
      return
    }
    closeTray()
    if touchMode == .touch {
      send(pointer.move(to: middle, in: picture))
    }
    systemAction(.lookUp)
  }

  /// Fingers began a system swipe.
  ///
  /// - Parameter fingers: Which fingers make it.
  func swipeBegan(_ fingers: SystemSwipe.Fingers) {
    note(.touch)
    swipe.began(fingers)
  }

  /// The swiping fingers moved: once the swipe's direction is decided, its action goes, once.
  ///
  /// - Parameter travel: Their middle's travel since they landed, in the window's points.
  func swipeMoved(by travel: CGPoint) {
    if let action = swipe.moved(by: travel) {
      systemAction(action)
    }
  }

  /// The swiping fingers lifted, or their pan was cancelled.
  func swipeEnded() {
    swipe.ended()
  }

  /// A system action, from a gesture or More's key for it: it goes for the Mac to carry out its own way, after Switch
  /// Apps' ⌘ comes up; no latch goes with it, and none is used up.
  ///
  /// - Parameter action: The action.
  func systemAction(_ action: SystemAction) {
    guard controlling else {
      return
    }
    keys.row { $0.interrupt(held: $1) }
    send(.systemAction(SystemActionRequest(action)))
  }
}
