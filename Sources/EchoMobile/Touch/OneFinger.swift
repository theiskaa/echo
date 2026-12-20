import CoreGraphics

/// One finger's stroke on Trackpad mode's pad, decided from its own samples rather than by gestures racing for it. The
/// drawn pointer moves with the finger at once, as a preview, while the Mac waits: a finger that goes past ``slack``
/// moves it for real, with all it went kept, as soon as its samples agree on a direction for ``quick``, or once
/// ``settle`` passed, as a third finger's swipe may still come, and never taps or presses after, even back within the
/// slack; one that lifts still within ``tapTime`` taps, its preview taken back; one that rests still for ``holdTime``
/// presses, the single hold. A finger that lands soon after a
/// tap, armed for a drag, that rests still for ``rest`` is prepared instead: nothing moves or goes until it moves past
/// ``commitDistance``, which commits the drag, and a still lift within ``tapTime`` is the tap's double click. A finger
/// returning to a drag's grace never presses on its own. Once it moves the pointer for real, a finger that rests holds
/// it still through its wobble (``FingerRest``). Another finger landing ends it all: a preview is taken back and
/// nothing goes, or what went ends. Each sample counts once, at its own time. Pure.
nonisolated struct OneFinger {
  /// What the stroke may become, as it landed.
  enum Role: Equatable {
    /// An ordinary stroke: a move, a tap or the single hold.
    case free
    /// One soon after a tap: a rest prepares a drag.
    case armed
    /// One that came back during a drag's grace: it carries the drag on, and never presses.
    case regrip
  }

  /// How a finger moved, at a sample.
  struct Motion: Equatable {
    /// Its travel, in points on the glass.
    var travel: CGPoint
    /// Its speed, in points a second.
    var speed: CGFloat
    /// When, on the touches' clock.
    var time: Duration
  }

  /// What goes, for the stage to carry out.
  enum Step: Equatable {
    /// The drawn pointer moves by this, here only: nothing goes to the Mac yet.
    case preview(Motion)
    /// What was previewed is taken back: the drawn pointer goes back to where it was.
    case withdraw
    /// The stroke moves: what was previewed goes to the Mac as it stands, this being all the finger travelled.
    case moveBegan(CGPoint)
    /// It moves on, the Mac told.
    case moved(Motion)
    /// A tap, at the pointer.
    case tap
    /// The single hold: the button goes down at the pointer.
    case press
    /// An armed finger rested: a drag waits on its move.
    case prepared
    /// The prepared finger moved past the commit distance: the button goes down where the pointer rested, and it moves
    /// by this.
    case committed(Motion)
    /// The stroke that moved, pressed or was prepared ended.
    case ended
  }

  /// How far a finger may drift and still tap or hold, in points. Trials weigh 3, 5 and 10.
  static let slack: CGFloat = 5
  /// How soon a finger past the slack whose samples agree on a direction moves for real. Trials weigh 16 and 25 ms.
  static let quick = Duration.milliseconds(25)
  /// How soon any finger past the slack moves for real: a third finger's swipe may land until then.
  static let settle = Duration.milliseconds(50)
  /// How long a still finger may rest and still tap.
  static let tapTime = StageGesture.tapTime
  /// How long a still finger rests before the single hold presses.
  static let holdTime = StageGesture.holdTime
  /// How long an armed finger rests still before a drag is prepared. Trials weigh 100, 150 and 200 ms.
  static let rest = Duration.milliseconds(150)
  /// How far a prepared finger moves before its drag presses, in points.
  static let commitDistance: CGFloat = 3
  // How closely the last step's direction follows the whole travel for the samples to agree: within 45 degrees.
  private static let agreement: CGFloat = 0.7

  private enum Stage: Equatable {
    case deciding
    case moving
    case pressing
    case prepared(at: CGPoint)
    case over
  }

  private var stage = Stage.over
  private var role = Role.free
  private var landed = Duration.zero
  private var last: FingerSample?
  private var travel = CGPoint.zero
  private var speed: CGFloat = .zero
  private var previewed = false
  // Whether the finger went past the slack in the stroke, which it can't take back by coming back within it.
  private var strayed = false
  private var rest = FingerRest()

  /// The widest a resting finger wobbled in the stroke, in points on the glass, for a debug build's log.
  var wobble: CGFloat {
    rest.wobble
  }

  /// Whether a stroke is under way.
  var isActive: Bool {
    stage != .over
  }

  /// When the stroke needs telling the time with no sample of its own: as a finger past the slack must move, a rest
  /// prepares, or a hold presses. Nil when nothing waits.
  var deadline: Duration? {
    guard stage == .deciding else {
      return nil
    }
    if strayed {
      return landed + Self.settle
    }
    switch role {
    case .free: return landed + Self.holdTime
    case .armed: return landed + Self.rest
    case .regrip: return nil
    }
  }

  /// The finger landed, beginning a stroke.
  ///
  /// - Parameters:
  ///   - sample: Where and when.
  ///   - role: What it may become.
  mutating func landed(_ sample: FingerSample, as role: Role) {
    self = OneFinger()
    stage = .deciding
    self.role = role
    landed = sample.time
    last = sample
  }

  /// The finger moved.
  ///
  /// - Parameter samples: Its places since the last, in order.
  /// - Returns: The steps.
  mutating func moved(_ samples: [FingerSample]) -> [Step] {
    samples.flatMap { moved(to: $0) }
  }

  /// The finger lifted, or its touch was cancelled.
  ///
  /// - Parameters:
  ///   - sample: Where and when.
  ///   - cancelled: Whether it was cancelled, which taps and moves nothing more.
  /// - Returns: The steps.
  mutating func lifted(_ sample: FingerSample, cancelled: Bool) -> [Step] {
    var steps = cancelled ? [] : moved(to: sample)
    defer { stage = .over }
    switch stage {
    case .deciding where cancelled:
      steps += previewed ? [.withdraw] : []
    case .deciding:
      let still = !strayed && sample.time - landed < Self.tapTime
      if still {
        steps += (previewed ? [.withdraw] : []) + [.tap]
      } else if travel != .zero {
        steps += [.moveBegan(travel), .ended]
      } else {
        steps += previewed ? [.withdraw] : []
      }
    case .prepared:
      let tap = !cancelled && sample.time - landed < Self.tapTime
      steps += tap ? [.tap] : [.ended]
    case .moving, .pressing:
      steps.append(.ended)
    case .over:
      break
    }
    return steps
  }

  /// Another finger landed: a preview is taken back and nothing goes, or what went ends.
  ///
  /// - Returns: The steps.
  mutating func joined() -> [Step] {
    defer { stage = .over }
    switch stage {
    case .deciding:
      return previewed ? [.withdraw] : []
    case .moving, .pressing, .prepared:
      return [.ended]
    case .over:
      return []
    }
  }

  /// The time came with no sample: a finger past the slack moves, a rest prepares, or a hold presses.
  ///
  /// - Parameter time: Now, on the touches' clock.
  /// - Returns: The steps.
  mutating func woke(at time: Duration) -> [Step] {
    guard stage == .deciding else {
      return []
    }
    let elapsed = time - landed
    if strayed {
      return elapsed >= Self.settle ? begin() : []
    }
    switch role {
    case .free where elapsed >= Self.holdTime:
      stage = .pressing
      restarted(at: time)
      return withdrawn() + [.press]
    case .armed where elapsed >= Self.rest:
      stage = .prepared(at: travel)
      restarted(at: time)
      return withdrawn() + [.prepared]
    default:
      return []
    }
  }

  // One sample of the finger, used once.
  private mutating func moved(to sample: FingerSample) -> [Step] {
    guard let last, stage != .over else {
      return []
    }
    let step = CGPoint(x: sample.point.x - last.point.x, y: sample.point.y - last.point.y)
    let seconds = (sample.time - last.time) / .seconds(1)
    if seconds > 0 {
      speed = Self.length(step) / seconds
    }
    self.last = sample
    guard step != .zero else {
      return []
    }
    travel = CGPoint(x: travel.x + step.x, y: travel.y + step.y)
    strayed = strayed || Self.length(travel) > Self.slack
    let motion = Motion(travel: step, speed: speed, time: sample.time)
    switch stage {
    case .deciding:
      previewed = true
      return [.preview(motion)] + decide(after: step, at: sample.time)
    case .moving, .pressing:
      guard let release = rest.moved(by: step, to: sample) else {
        return []
      }
      let seconds = release.span / .seconds(1)
      let pace = seconds > 0 ? Self.length(release.travel) / seconds : speed
      return [.moved(Motion(travel: release.travel, speed: pace, time: sample.time))]
    case .prepared(let rested):
      let since = CGPoint(x: travel.x - rested.x, y: travel.y - rested.y)
      guard Self.length(since) > Self.commitDistance else {
        return []
      }
      stage = .moving
      rest.began(at: sample)
      return [.committed(Motion(travel: since, speed: speed, time: sample.time))]
    case .over:
      return []
    }
  }

  // Whether a deciding finger moves now: past the slack, and either its samples agree soon or the settle passed.
  private mutating func decide(after step: CGPoint, at time: Duration) -> [Step] {
    let length = Self.length(travel)
    guard length > Self.slack else {
      return []
    }
    let elapsed = time - landed
    let along = (step.x * travel.x + step.y * travel.y) / (Self.length(step) * length)
    guard elapsed >= Self.settle || elapsed >= Self.quick && along >= Self.agreement else {
      return []
    }
    return begin()
  }

  // The stroke moves, all it travelled kept.
  private mutating func begin() -> [Step] {
    stage = .moving
    if let last {
      rest.began(at: last)
    }
    return [.moveBegan(travel)]
  }

  // The finger rested until a decision: its next move's speed is measured from then, as a landing's is, not across
  // the rest, and it holds still from there.
  private mutating func restarted(at time: Duration) {
    last = last.map { FingerSample(point: $0.point, time: time) }
    if let last {
      rest.began(at: last)
    }
  }

  // A preview taken back, if there was one.
  private mutating func withdrawn() -> [Step] {
    defer { previewed = false }
    return previewed ? [.withdraw] : []
  }

  private static func length(_ point: CGPoint) -> CGFloat {
    hypot(point.x, point.y)
  }
}
