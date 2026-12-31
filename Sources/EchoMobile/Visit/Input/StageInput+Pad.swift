import CoreGraphics
import EchoUI
import EchoWire

extension StageInput {
  /// When the pad needs telling the time with no sample of its own: its stroke's next decision, or the end of a drag's
  /// grace; nil when nothing waits.
  var padDeadline: Duration? {
    let deadlines = [oneFinger.deadline, padDrag.deadline].compactMap(\.self)
    return deadlines.min()
  }

  /// Whether the pad holds the primary button down: a single hold's press or a drag's.
  var padHolds: Bool {
    padDrag.holds
  }

  /// The person pressed a Take Control whose place may be the pad's once it goes: the second tap of a quick two on it
  /// clicks nothing where it lands on the pad.
  func takenOnPad() {
    tookOnPad = elapsed()
  }

  /// A first finger landed on Trackpad mode's pad, beginning a stroke that does what `stroke` says: on the pad it may
  /// carry a drag on, or be armed for one by a tap just before. One landing on the picture or stepping the switcher
  /// lets go of a drag held first, so nothing jumps with the button down.
  ///
  /// - Parameters:
  ///   - sample: Where and when, on the glass.
  ///   - stroke: What its stroke does, as it landed.
  ///   - locks: Whether the drag lock is on, so a drag that moved holds after its lift until a tap.
  ///   - point: Where in the window, for a tap on a word being said; nil for nowhere.
  ///   - picture: The picture's size.
  /// - Returns: What the stage shows of it.
  @discardableResult
  func padLanded(
    _ sample: FingerSample,
    stroke: FingerStroke,
    locks: Bool = false,
    inWindow point: CGPoint? = nil,
    in picture: CGSize
  ) -> [PadSign] {
    padStroke = PadStroke(
      does: stroke,
      locks: locks,
      point: point,
      isPractice: practising || justNow(lessonRun.endedAt),
      settles: justNow(tookOnPad)
    )
    // A grace that ended before this landing was told ends first, so a finger back too late carries nothing on.
    let signs = padDrag.woke(at: sample.time) ? dropped(in: picture, at: sample.time, byHand: true) : []
    guard case .pointer = stroke else {
      oneFinger.landed(sample, as: .free)
      return signs + (padDrag.letGo() ? dropped(in: picture, at: sample.time, byHand: false) : [])
    }
    let role = padDrag.landed(at: sample.time, arms: stroke == .pointer(Click.primary))
    if role == .regrip {
      decided(.regrip, at: sample.time)
    }
    oneFinger.landed(sample, as: role)
    return signs
  }

  /// The pad's finger moved.
  ///
  /// - Parameters:
  ///   - samples: Its places since the last.
  ///   - room: How it moves the pointer.
  /// - Returns: What the stage shows of it.
  func padMoved(_ samples: [FingerSample], in room: PadTravel) -> [PadSign] {
    samples.flatMap { sample in
      overdue(at: sample.time, in: room) + carry(oneFinger.moved([sample]), in: room, at: sample.time)
    }
  }

  /// The pad's finger lifted, or its touch was cancelled: a drag waits out its grace or the lock, a press lets go, and
  /// a cancelled touch lets go of everything, unfelt. Once what it did shows, ``movesEnded()`` sends its last point.
  ///
  /// - Parameters:
  ///   - sample: Where and when.
  ///   - cancelled: Whether it was cancelled.
  ///   - room: How it moves the pointer.
  /// - Returns: What the stage shows of it.
  func padLifted(_ sample: FingerSample, cancelled: Bool, in room: PadTravel) -> [PadSign] {
    // A cancel decides nothing that was due before it: a hold whose wake came late never presses as its touch goes.
    var signs = cancelled ? [] : overdue(at: sample.time, in: room)
    signs += carry(oneFinger.lifted(sample, cancelled: cancelled), in: room, at: sample.time)
    measure { $0.rested(wobbling: oneFinger.wobble) }
    // A practised press whose lesson ended under the finger waits for nothing, as the Mac never had it.
    let practiceOver = practice.holds && !practising
    let drops = cancelled || practiceOver ? padDrag.letGo() : padDrag.lifted(locks: padStroke.locks, at: sample.time)
    if drops {
      signs += dropped(in: room.picture, at: sample.time, byHand: !cancelled)
    }
    return signs
  }

  /// Another finger joined the pad's: what the one had under way ends, and nothing of it goes that hadn't; a button
  /// the pad held comes up first, unfelt, and the fingers hold off until every one lifts.
  ///
  /// - Parameters:
  ///   - room: How it moves the pointer.
  ///   - time: When, on the touches' clock.
  /// - Returns: What the stage shows of it.
  func padJoined(in room: PadTravel, at time: Duration) -> [PadSign] {
    var signs = carry(oneFinger.joined(), in: room, at: time)
    if padDrag.letGo() {
      signs += dropped(in: room.picture, at: time, byHand: false) + [.holdOff]
    }
    return signs
  }

  /// The pad's deadline came: its stroke decides, or a drag's grace ends, a drop the person made by lifting.
  ///
  /// - Parameters:
  ///   - time: Now, on the touches' clock.
  ///   - room: How it moves the pointer.
  /// - Returns: What the stage shows of it.
  func padWoke(at time: Duration, in room: PadTravel) -> [PadSign] {
    var signs = carry(oneFinger.woke(at: time), in: room, at: time)
    if padDrag.woke(at: time) {
      signs += dropped(in: room.picture, at: time, byHand: true)
    }
    return signs
  }

  /// VoiceOver's Start Drag: the primary button goes down at the pointer and the lock holds it, felt as a grab, until
  /// a tap of the pad or Drop.
  ///
  /// - Parameters:
  ///   - picture: The picture's size.
  ///   - time: When, on the touches' clock.
  /// - Returns: Where it went down; nil while watching, covered, or with a button held already.
  @discardableResult
  func startDrag(in picture: CGSize, at time: Duration) -> CGPoint? {
    guard !padDrag.holds, !pointer.holds else {
      return nil
    }
    let at = pointerPoint(in: picture)
    guard press(Click.primary, at: at, in: picture, time: time, by: .touch, reach: touch.reach) == .goes,
      pointer.holds
    else {
      dragPicked()
      return nil
    }
    padDrag.startedByAction()
    haptics.feel(.grab)
    return at
  }

  /// VoiceOver's Drop: the button the pad holds comes up where the pointer is, felt as a drop.
  ///
  /// - Parameters:
  ///   - picture: The picture's size.
  ///   - time: When, on the touches' clock.
  /// - Returns: Whether a button was held, which came up.
  @discardableResult
  func dropDrag(in picture: CGSize, at time: Duration) -> Bool {
    guard padDrag.letGo() else {
      return false
    }
    _ = dropped(in: picture, at: time, byHand: true)
    return true
  }

  // Whether that was within the settle (``KeyRowLayout/settle``), on the input's own clock.
  private func justNow(_ time: Duration?) -> Bool {
    time.map { elapsed() - $0 < KeyRowLayout.settle } ?? false
  }

  // Decisions whose time passed before a sample later than it was told, in order at their own times, so a wake that
  // came late never lets a later sample decide in its place.
  private func overdue(at time: Duration, in room: PadTravel) -> [PadSign] {
    var signs: [PadSign] = []
    while let deadline = padDeadline, deadline <= time {
      signs += padWoke(at: deadline, in: room)
      guard padDeadline != deadline else {
        break
      }
    }
    return signs
  }

  /// The pad is forgotten, as everything held was let go: a preview goes back to where the Mac has the pointer, and
  /// nothing more of the stroke, the drag or the tap that armed one goes. The lesson's drag goes back to its start.
  func forgetPad() {
    if let previewFrom {
      touch.cursor = previewFrom
    }
    previewFrom = nil
    oneFinger = OneFinger()
    padDrag = PadDrag()
    lessonDragCut()
  }

  /// The pad's stroke ended and what it did shows: the move waiting for the screen's next refresh goes now, so the
  /// last true point is never late, as nothing more of the stroke comes to send it.
  func movesEnded() {
    visit?.movesEnded()
  }

  /// The pad's gestures were cut short while control goes on: a button the pad held comes up where the pointer is,
  /// and the pad is forgotten.
  ///
  /// - Parameter picture: The picture's size.
  func padCut(in picture: CGSize) {
    if padDrag.holds {
      release(Click.primary, at: pointerPoint(in: picture), in: picture)
    }
    forgetPad()
  }

  // The stroke's steps carried out as its kind says: the pad's move the pointer, preview first, tap, press and drag;
  // the picture's over a pad in an upright roomy room place the pointer under the finger; while Switch Apps is held
  // a stroke steps the switcher.
  private func carry(_ steps: [OneFinger.Step], in room: PadTravel, at time: Duration) -> [PadSign] {
    steps.flatMap { step -> [PadSign] in
      switch padStroke.does {
      case .pointer(let button):
        carryPointer(step, button: button, in: room, at: time)
      case .place:
        carryPlace(step)
      case .switcher:
        carrySwitcher(step)
      case .scroll:
        []
      }
    }
  }

  private func carryPointer(_ step: OneFinger.Step, button: UInt8, in room: PadTravel, at time: Duration) -> [PadSign] {
    let picture = room.picture
    // A stroke that landed as practice, or just after the lesson ended, presses and clicks nothing.
    let practiceOver = padStroke.isPractice && !practising
    switch step {
    case .tap where practiceOver || padStroke.settles, .press where practiceOver, .committed where practiceOver:
      return []
    case .preview(let motion):
      return [.pointer(pointerPreviewed(room.step(motion), in: picture))]
    case .withdraw:
      return [.pointer(previewWithdrawn(in: picture))]
    case .moveBegan:
      decided(.move, at: time)
      padDrag.moved()
      return [.pointer(previewTaken(in: picture, at: time))]
    case .moved(let motion):
      padDrag.moved()
      return [.pointer(pointerMoved(room.step(motion), in: picture))]
    case .tap:
      return padTapped(button, in: picture, at: time)
    case .press:
      guard let place = holdPressed(Click.primary, at: .zero, in: picture, time: time) else {
        return []
      }
      guard !dragPicked() else {
        return []
      }
      padDrag.pressed()
      // The held button's travel takes the finger's speed from rest, as a free pointer's does from a landing.
      touch.landed(at: time)
      return [.pressed(place.point)]
    case .prepared:
      decided(.prepare, at: time)
      return []
    case .committed(let motion):
      guard let at = dragPressed(in: picture, at: time) else {
        return []
      }
      return [.pressed(at), .pointer(pointerMoved(room.step(motion), in: picture))]
    case .ended:
      return [.ended]
    }
  }

  // A tap of the pad: it drops a button held, clicking nothing; on a word being said it has that fixed, clicking
  // nothing either; else it clicks at the pointer, and one finger's primary click, not a pick in the Mac's switcher,
  // arms the next touch for a drag.
  private func padTapped(_ button: UInt8, in picture: CGSize, at time: Duration) -> [PadSign] {
    let corner = button != Click.primary
    if padDrag.tapped() == .drops {
      let drop = dropped(in: picture, at: time, byHand: true)
      return drop + (corner ? [.clicked(pointerPoint(in: picture), corner: true)] : [])
    }
    if !braked, let point = padStroke.point, talk?.fixWord(point) == true {
      padDrag.disarm()
      return []
    }
    // A tap that picks an app in the Mac's switcher clicks nothing, so it arms nothing either. A practised tap arms
    // the next touch as a real one does, as the lesson teaches a whole drag, and what it presses stays practice.
    let picks = keys.isSwitching
    guard let place = tap(button, at: .zero, in: picture, time: time, corner: corner) else {
      padDrag.disarm()
      return []
    }
    padDrag.clicked(arms: !corner && !picks, at: time)
    return [.clicked(place.point, corner: corner)]
  }

  // A prepared touch moved past the commit distance: the clicks' row ends and the primary button goes down once,
  // counted one, where the pointer rested, felt as a grab; its travel takes the finger's speed from rest.
  private func dragPressed(in picture: CGSize, at time: Duration) -> CGPoint? {
    pointer.startOver()
    let at = pointerPoint(in: picture)
    guard press(Click.primary, at: at, in: picture, time: time, by: .touch, reach: touch.reach) == .goes else {
      dragPicked()
      return nil
    }
    padDrag.committed()
    haptics.feel(.grab)
    decided(.commit, at: time)
    touch.landed(at: time)
    return at
  }

  // Whether the pad's press only picked an app in the Mac's switcher, which is then done with it: nothing is held and
  // no release follows it, so left there it would keep the next press's button from coming up.
  @discardableResult
  private func dragPicked() -> Bool {
    picking.remove(Click.primary) != nil
  }

  // The pad's button comes up where the pointer is: felt as a drop only where the person made it, by a lift, a tap or
  // a grace run out, and silent where it was cut short, by a cancel, another finger or a landing elsewhere. The
  // lesson's drag hears which.
  private func dropped(in picture: CGSize, at time: Duration, byHand: Bool) -> [PadSign] {
    decided(.drop, at: time)
    holdLifted(Click.primary, in: picture, felt: byHand)
    practised { $0.dropped(byHand: byHand, at: $1) }
    return [.released]
  }

  private func carryPlace(_ step: OneFinger.Step) -> [PadSign] {
    switch step {
    case .moveBegan, .moved, .committed, .tap, .press:
      [.place]
    case .ended:
      [.ended]
    case .preview, .withdraw, .prepared:
      []
    }
  }

  private func carrySwitcher(_ step: OneFinger.Step) -> [PadSign] {
    switch step {
    case .moveBegan(let travel):
      slideSwitcher(by: travel.x)
    case .moved(let motion), .committed(let motion):
      slideSwitcher(by: motion.travel.x)
    case .ended:
      switcherStrokeEnded()
    case .preview, .withdraw, .tap, .press, .prepared:
      break
    }
    return []
  }

  // The drawn pointer moves by a finger's step here alone, from where the Mac has it, which a withdraw goes back to.
  private func pointerPreviewed(_ finger: FingerMove, in picture: CGSize) -> CGPoint {
    if previewFrom == nil {
      previewFrom = touch.cursor
    }
    measure { $0.moved(by: hypot(finger.travel.x, finger.travel.y), at: finger.time) }
    return touch.cursor.move(finger, in: picture)
  }

  // The preview is taken back: the drawn pointer is where the Mac has it.
  private func previewWithdrawn(in picture: CGSize) -> CGPoint {
    if let previewFrom {
      touch.cursor = previewFrom
    }
    previewFrom = nil
    return touch.cursor.point(in: picture)
  }

  // The preview goes to the Mac as it stands, a move the person meant, which ends the clicks' row; a button the pad
  // holds goes with it.
  private func previewTaken(in picture: CGSize, at time: Duration) -> CGPoint {
    previewFrom = nil
    note(.touch)
    pointer.startOver()
    let point = touch.cursor.point(in: picture)
    send(pointer.move(to: point, in: picture))
    measure { $0.sent(at: time) }
    return point
  }
}
