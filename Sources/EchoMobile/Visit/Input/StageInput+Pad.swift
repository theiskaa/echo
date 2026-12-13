import CoreGraphics
import EchoWire

extension StageInput {
  /// When the pad's stroke needs telling the time with no sample of its own; nil when nothing waits.
  var padDeadline: Duration? {
    oneFinger.deadline
  }

  /// A first finger landed on Trackpad mode's pad, beginning a stroke that does what `stroke` says.
  ///
  /// - Parameters:
  ///   - sample: Where and when, on the glass.
  ///   - stroke: What its stroke does, as it landed.
  func padLanded(_ sample: FingerSample, stroke: FingerStroke) {
    padStroke = stroke
    oneFinger.landed(sample, as: .free)
  }

  /// The pad's finger moved.
  ///
  /// - Parameters:
  ///   - samples: Its places since the last.
  ///   - room: The room it moves the pointer in.
  /// - Returns: What the stage shows of it.
  func padMoved(_ samples: [FingerSample], in room: PadTravel) -> [PadSign] {
    guard let time = samples.last?.time else {
      return []
    }
    return carry(oneFinger.moved(samples), in: room, at: time)
  }

  /// The pad's finger lifted, or its touch was cancelled.
  ///
  /// - Parameters:
  ///   - sample: Where and when.
  ///   - cancelled: Whether it was cancelled.
  ///   - room: The room it moves the pointer in.
  /// - Returns: What the stage shows of it.
  func padLifted(_ sample: FingerSample, cancelled: Bool, in room: PadTravel) -> [PadSign] {
    carry(oneFinger.lifted(sample, cancelled: cancelled), in: room, at: sample.time)
  }

  /// Another finger joined the pad's: what the one had under way ends, and nothing of it goes that hadn't.
  ///
  /// - Parameters:
  ///   - room: The room it moves the pointer in.
  ///   - time: When, on the touches' clock.
  /// - Returns: What the stage shows of it.
  func padJoined(in room: PadTravel, at time: Duration) -> [PadSign] {
    carry(oneFinger.joined(), in: room, at: time)
  }

  /// The pad's stroke's deadline came.
  ///
  /// - Parameters:
  ///   - time: Now, on the touches' clock.
  ///   - room: The room it moves the pointer in.
  /// - Returns: What the stage shows of it.
  func padWoke(at time: Duration, in room: PadTravel) -> [PadSign] {
    carry(oneFinger.woke(at: time), in: room, at: time)
  }

  /// The pad's stroke is forgotten, as everything held was let go or its gestures were cut short: a preview goes back
  /// to where the Mac has the pointer, and nothing more of the stroke goes.
  func forgetPad() {
    if let previewFrom {
      touch.cursor = previewFrom
    }
    previewFrom = nil
    oneFinger = OneFinger()
    padHolds = false
  }

  /// The pad's gestures were cut short while control goes on: the single hold's button comes up where the pointer is,
  /// and the stroke is forgotten.
  ///
  /// - Parameter picture: The picture's size.
  func padCut(in picture: CGSize) {
    if padHolds {
      holdLifted(Click.primary, in: picture)
    }
    forgetPad()
  }

  // The stroke's steps carried out as its kind says: the pad's move the pointer, preview first, tap, and press; the
  // picture's over a pad place the pointer under the finger; while Switch Apps is held a stroke steps the switcher.
  private func carry(_ steps: [OneFinger.Step], in room: PadTravel, at time: Duration) -> [PadSign] {
    steps.flatMap { step -> [PadSign] in
      switch padStroke {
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
    switch step {
    case .preview(let motion):
      return [.pointer(pointerPreviewed(room.step(motion), in: picture))]
    case .withdraw:
      return [.pointer(previewWithdrawn(in: picture))]
    case .moveBegan:
      decided(.move, at: time)
      return [.pointer(previewTaken(in: picture, at: time))]
    case .moved(let motion), .committed(let motion):
      return [.pointer(pointerMoved(room.step(motion), in: picture))]
    case .tap:
      let corner = button != Click.primary
      guard let place = tap(button, at: .zero, in: picture, time: time, corner: corner) else {
        return []
      }
      return [.clicked(place.point, corner: corner)]
    case .press:
      guard let place = holdPressed(Click.primary, at: .zero, in: picture, time: time) else {
        return []
      }
      padHolds = true
      // The held button's travel takes the finger's speed from rest, as a free pointer's does from a landing.
      touch.landed(at: time)
      return [.pressed(place.point)]
    case .prepared:
      return []
    case .ended:
      guard padHolds else {
        return [.ended]
      }
      padHolds = false
      holdLifted(Click.primary, in: picture)
      return [.released, .ended]
    }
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

  // The preview goes to the Mac as it stands, a move the person meant, which ends the clicks' row.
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
