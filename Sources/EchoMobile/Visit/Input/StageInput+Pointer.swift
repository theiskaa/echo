import CoreGraphics
import EchoWire

/// The pointer's part of the stage's input, from a trackpad, a mouse or the Pencil: its moves, its buttons, a
/// trackpad's and a wheel's scrolls, and the coast after a scroll's lift.
extension StageInput {
  /// Whether the coast after a lift goes on.
  var isCoasting: Bool {
    pointer.isCoasting
  }

  /// The pointer moved, hovering or dragging.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the picture's own points from its top left.
  ///   - picture: The picture's size.
  ///   - input: What moved it, when that is what the person last used, as a finger or the Pencil is; nil for a
  ///     trackpad's or a mouse's pointer, whose clicks alone count as used.
  func move(to point: CGPoint, in picture: CGSize, by input: LastInput? = nil) {
    if let input {
      note(input)
    }
    send(pointer.move(to: point, in: picture), by: input ?? .keyOrClick)
  }

  /// A button went down. While watching, Control bounces instead.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - time: When it went down.
  ///   - input: What pressed it: a trackpad's or mouse's click, or a finger's or the Pencil's tap.
  ///   - reach: How far from the last press one may be and still count with it: a pointer's, or a finger's.
  /// - Returns: How the click began.
  @discardableResult
  func press(
    _ button: UInt8,
    at point: CGPoint,
    in picture: CGSize,
    time: Duration,
    by input: LastInput,
    reach: CGFloat
  ) -> ClickStart {
    let start = clickBegins(at: point, in: picture, by: input)
    switch start {
    case .goes:
      // A button the pad's drag holds comes up before a mouse or the Pencil presses it again, so one owner lets it go.
      if button == Click.primary, padDrag.letGo() {
        release(button, at: point, in: picture)
        lessonDragCut()
      }
      let row = pointer.row
      for message in pointer.press(button, at: point, in: picture, time: time, reach: reach) {
        let landed = send(message, by: input)
        // Only a press that went down comes up: one outside the picture sends nothing, so neither does its release.
        guard case .click = message else {
          continue
        }
        if landed {
          clicked(button, at: point, in: picture)
        } else if !practises(input) {
          // It landed nowhere: it holds nothing and counts in no row.
          send(pointer.release(button, at: point, in: picture), by: input)
          pointer.row = row
          return .watching
        }
        pressed.insert(button)
      }
    case .picksApp:
      picking.insert(button)
    case .watching:
      break
    }
    return start
  }

  /// How a click begins.
  enum ClickStart {
    /// It goes to the Mac.
    case goes
    /// It only picked the app under the pointer in the Mac's switcher.
    case picksApp
    /// It went nowhere: the person only watches and Control bounced, the list of Macs covered the picture and went, or
    /// the picture takes no click until a new start's, or a display switched to, shows, so it counts toward no double
    /// click either.
    case watching
  }

  /// The display or the session changed: the last click is forgotten, so nothing goes back to a place of another, the
  /// next click counts one, and the Mac is told where the pointer is again before anything acts at it.
  func forgetPlaces() {
    lastClick = nil
    pointerPlace = nil
    clickAim.forget()
    pointer.startOver()
    touch.pointerTold = false
  }

  /// Files were let go over the picture: the Mac's pointer goes where they land, so it is told where the pointer is
  /// drawn again before the next gesture acts at it.
  func filesDropped() {
    touch.pointerTold = false
  }

  /// Another display is switched to: before what lands at a place waits for the new one, a coast under way ends where
  /// it went, so it never carries on over another display, every button held comes up, and the pad's drag and the
  /// gestures under way end; then the places are forgotten, as the buttons' ups told the Mac of the old display's.
  func displaySwitched() {
    letGoOfPointer()
    forgetPlaces()
  }

  /// A press of `button` went to the Mac at `point`: a primary one is the last click.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where, in the picture's own points.
  ///   - picture: The picture's size.
  func clicked(_ button: UInt8, at point: CGPoint, in picture: CGSize) {
    guard button == Click.primary, picture.width > 0, picture.height > 0 else {
      return
    }
    let place = CGPoint(x: point.x / picture.width, y: point.y / picture.height)
    lastClick = place
    clickAim.clicked(place, at: elapsed())
  }

  /// Bounces Control for something typed, clicked or slid at the picture that goes nowhere, as the person only watches
  /// a Mac they may control; not with something over it, nor once they chose Control, which is waiting to go on.
  ///
  /// - Returns: Whether it does.
  @discardableResult
  func bounceControl() -> Bool {
    guard !covered, !keysAreTheirs, chrome?.canControl == true else {
      return false
    }
    events.watchingInput()
    return true
  }

  /// A click begins. While the list of Macs covers the picture, the click only asks for it to go, as a click beside a
  /// sidebar over a page does. While watching a Mac they may control, Control bounces, unless it is chosen already, as
  /// over a paused picture. While the trackpad's lesson is practised a finger's or the Pencil's is practice: the keys
  /// row is left as it is, Switch Apps open and a latched key unused; a trackpad's or a mouse's ends a lesson that
  /// began by itself. While Switch Apps from the keys row holds ⌘, a click picks the app under the pointer: the pointer
  /// goes there and ⌘ comes up, and no click goes, which would land as a ⌘-click on whatever is under the switcher.
  ///
  /// - Parameters:
  ///   - point: Where it clicks, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - input: What clicks: a trackpad's or mouse's click, or a finger's or the Pencil's tap.
  /// - Returns: How it begins.
  func clickBegins(at point: CGPoint, in picture: CGSize, by input: LastInput) -> ClickStart {
    note(input)
    guard !covered else {
      events.uncover()
      return .watching
    }
    guard controlling else {
      // Over a paused picture it was meant to go, so what is typed after it is for where it would have clicked.
      words.hold.acts(at: elapsed())
      bounceControl()
      return .watching
    }
    guard !practises(input) else {
      return .goes
    }
    if input == .keyOrClick {
      leaveLesson()
    }
    guard !fence.awaits else {
      return .watching
    }
    // What the person said just before is for the field they click away from.
    talk?.settle?()
    forgetTail(.move)
    typedMayMove()
    if keys.isSwitching {
      send(pointer.move(to: point, in: picture), by: input)
      keys.row { $0.endSwitch(held: $1) }
      return .picksApp
    }
    keys.row { $0.interrupt(held: $1) }
    return .goes
  }

  /// The view moved under the pointer by the map or VoiceOver: every button down comes up where the pointer is, so
  /// bringing the pointer along after it drags nothing on the Mac.
  ///
  /// - Parameter picture: The picture's size.
  func viewMoved(in picture: CGSize) {
    for button in pressed.sorted() {
      release(button, at: pointerPoint(in: picture), in: picture)
    }
    forgetPad()
  }

  /// A button came up: it comes up on the Mac only if its press went down there. One pressed as practice for the
  /// trackpad's lesson, which held the pointer's moves back while it was down, sends the pointer to where Trackpad
  /// mode draws it as it comes up, with no button, so the Mac's is there too; it uses no latched key of the row.
  ///
  /// - Parameters:
  ///   - button: The button's number for the wire.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  /// - Returns: Whether it came up, here as practice too: its press went down.
  @discardableResult
  func release(_ button: UInt8, at point: CGPoint, in picture: CGSize) -> Bool {
    guard controlling, picking.remove(button) == nil, pressed.remove(button) != nil else {
      return false
    }
    let practised = practice.holds
    send(pointer.release(button, at: point, in: picture))
    guard !practised else {
      if !practice.holds {
        send(pointer.move(to: touch.cursor.point(in: picture), in: picture))
      }
      return true
    }
    keys.row { $0.use(held: $1) }
    return true
  }

  /// A trackpad's two fingers scrolled, as the Mac's pointer goes to where they begin; or, begun with the key chosen
  /// for it held alone, they swipe as three fingers on a Mac's trackpad do, and nothing of theirs scrolls; or, begun
  /// off the picture, nothing goes (``TrackpadScroll``).
  ///
  /// - Parameters:
  ///   - translation: The movement since the last, in points.
  ///   - phase: Where the gesture is.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - picture: The picture's size.
  ///   - held: The modifiers held on the keyboard.
  func scroll(
    _ translation: CGPoint,
    phase: ScrollPhase,
    at point: CGPoint,
    in picture: CGSize,
    holding held: Modifiers = []
  ) {
    guard controlling else {
      return
    }
    if phase == .began {
      let kind = trackpadScroll.began(
        onPicture: StagePointer.contains(point, picture),
        keyboard: held.union(keys.heldModifiers),
        down: keys.rowModifiers.union(macModifiers),
        key: choice().swipeKey
      )
      if kind == .swipe {
        send(pointer.endCoast())
        touch.swipe.began(.trackpadWithKey)
      }
    }
    switch trackpadScroll.kind {
    case .scroll:
      break
    case .swipe:
      keySwiped(translation, phase: phase)
      return
    case .nothing:
      return
    }
    if phase == .began {
      keys.row { $0.interrupt(held: $1) }
    }
    for message in pointer.scroll(translation, phase: phase, at: point, in: picture) {
      send(message, by: .keyOrClick)
    }
    if phase == .ended || phase == .cancelled {
      keys.row { $0.use(held: $1) }
    }
  }

  /// A mouse wheel stepped; as its turning begins, the Mac's pointer goes to where it turns first. A step off the
  /// picture, over the room a zoom leaves beside it, sends nothing.
  ///
  /// - Parameters:
  ///   - translation: The movement, in points.
  ///   - point: Where the pointer is, in the picture's own points.
  ///   - begins: Whether the turning begins with this step.
  ///   - picture: The picture's size.
  func wheel(_ translation: CGPoint, at point: CGPoint, begins: Bool, in picture: CGSize) {
    guard controlling, StagePointer.contains(point, picture) else {
      return
    }
    if begins {
      for message in pointer.scrollBegins(at: point, in: picture) {
        send(message, by: .keyOrClick)
      }
    }
    guard translation != .zero else {
      return
    }
    keys.row { $0.interrupt(held: $1) }
    for message in pointer.wheel(translation) {
      send(message, by: .keyOrClick)
    }
    keys.row { $0.use(held: $1) }
  }

  /// The fingers lifted after a scroll: whether it coasts, as the stage's refreshes then step it.
  ///
  /// - Parameters:
  ///   - velocity: Their speed, in points a second.
  ///   - now: When, on the refreshes' clock.
  /// - Returns: Whether it coasts.
  func lift(_ velocity: CGPoint, at now: Duration) -> Bool {
    controlling && !scrollRefused && trackpadScroll.kind == .scroll && pointer.lift(velocity, at: now)
  }

  // The key's swipe moved, its one action going once its direction is decided, or it ended.
  private func keySwiped(_ translation: CGPoint, phase: ScrollPhase) {
    switch phase {
    case .began, .changed:
      swipeMoved(by: trackpadScroll.moved(by: translation), of: .keyOrClick)
    case .ended, .cancelled:
      swipeEnded()
    case .none, .mayBegin:
      break
    }
  }

  /// A refresh while coasting.
  ///
  /// - Parameter now: When, on the refreshes' clock.
  /// - Returns: Whether it still coasts.
  func coast(at now: Duration) -> Bool {
    send(pointer.coast(at: now))
    measure { $0.coasted(at: now) }
    if !pointer.isCoasting {
      measured { $0.coastEnded(.stop, at: now) }
    }
    return pointer.isCoasting
  }
}
