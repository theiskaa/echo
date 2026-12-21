import CoreGraphics
import EchoWire

/// Two fingers moving on the picture, from landing to lift: Notification Center's swipe when they land in its band at
/// the right edge, which makes them no pinch; else a scroll of the Mac or a pinch of the picture, whichever their own
/// samples show first, read together from the same places: the travel of their middle against the spread between them,
/// the travel from where the two landed and the spread from where they settled. Nothing of them goes until the count of
/// fingers has settled at two (``FingerCount``); what they moved meanwhile isn't sent in one burst as the scroll
/// begins, but a share with the first step and the rest caught up over the next few, so the Mac's page starts smoothly
/// and still ends where the fingers did. Their speed at the lift, which a coast starts from, is read from their own
/// last samples (``LiftSpeed``). A third finger ends what is under way there, a scroll with no coast and none of its
/// held travel, and nothing more of these two goes. Every lift ends what is under way and leaves the next two to decide
/// afresh. Pure.
nonisolated struct TwoFingerPan {
  /// What the two fingers make now.
  enum State: Equatable {
    /// Nothing yet: they haven't moved far enough, or they pinch.
    case idle
    /// Notification Center's swipe.
    case swipe
    /// A scroll of the Mac.
    case scrolling
    /// A scroll a third finger ended.
    case ended
  }

  /// What goes, as the fingers move.
  enum Step: Equatable {
    /// Notification Center's swipe began.
    case swipeBegan
    /// The swipe's fingers have travelled this far since they landed, in the stage's points.
    case swipeMoved(CGPoint)
    /// The swipe ended.
    case swipeEnded
    /// The Mac scrolls this far, in the stage's points, in this phase.
    case scroll(CGPoint, ScrollPhase)
  }

  /// How far the fingers spread or close, as a share of their first distance, for a pinch: two fingers scrolling
  /// together drift apart a little, which mustn't zoom the picture. Unmeasured.
  private static let spread: CGFloat = 0.1
  /// How far toward ``spread`` the fingers have spread, ahead of their travel toward ``travel``, for the picture to
  /// start zooming here before they are told a pinch: 3% of their first distance, which a gentle pinch spreads in a
  /// few touch frames; a scroll that drifts this far apart before it travels zooms the picture a little and gives it
  /// back as the scroll is told. A starting value.
  private static let lean: CGFloat = 0.3
  /// How far their middle travels, in points, for a scroll. Unmeasured.
  private static let travel: CGFloat = 10
  /// The share of the travel held before a scroll began that goes with each step: its first, then each after it, of
  /// what is still held. Trials weigh a third, a half and all at once.
  static let catchUp: CGFloat = 0.5
  /// Under this much held travel, in points, the rest goes with the next step.
  private static let leastHeld: CGFloat = 1

  /// What they make now.
  private(set) var state = State.idle
  /// Whether they pinch, which scrolls nothing, or scroll, which never zooms the picture: decided once while they
  /// stay down, by which their samples show first, the spread or the travel; nil until then.
  private(set) var pinches: Bool?
  /// Whether they look like a pinch: told one, or not yet told either and once spread past ``lean`` further than they
  /// had travelled, which holds till they are told, so a drift meanwhile never lets the zoom go and take it again; the
  /// picture zooms here meanwhile, as nothing of it goes to the Mac.
  var leans: Bool {
    pinches ?? leaning
  }
  /// Where the two landed, their middle in the stage's points, and how far they have spread since, as a share of
  /// their first distance; nil before their first sample.
  var spreadSince: (landed: CGPoint, spread: CGFloat)? {
    landing.map { ($0.middle, $0.spread > 0 ? latest / $0.spread : 1) }
  }
  // How far their middle has travelled since they began to move, as the pan reads it.
  private var travel = CGPoint.zero
  // The travel held before the scroll began that is still to go.
  private var held = CGPoint.zero
  // Whether they swipe for Notification Center once they act: they landed in its band, and didn't pinch first.
  private var fromRightEdge = false
  // Where the two landed: their middle and the distance between them; nil before their first sample.
  private var landing: (middle: CGPoint, spread: CGFloat)?
  // When their first sample came, from which they settle.
  private var pairedAt = Duration.zero
  // The distance between them as they settled, which a pinch is told from.
  private var settledSpread: CGFloat = 0
  // The distance between them at their latest sample, and whether they lean to a pinch before either is told.
  private var latest: CGFloat = 0
  private var leaning = false
  private var lift = LiftSpeed()

  /// A second finger landed beside the first: the two are read afresh from their next sample, and decide afresh.
  mutating func paired() {
    landing = nil
    lift = LiftSpeed()
    pinches = nil
    leaning = false
  }

  /// The two fingers are here: the first sample after they paired is where they landed, and each after it may decide
  /// whether they pinch or scroll, by whichever of their spread and their middle's travel went further past its mark;
  /// where two fingers scroll nothing, as in Touch mode, only their spread decides.
  ///
  /// - Parameters:
  ///   - middle: Their middle, in the stage's points.
  ///   - spread: The distance between them, in points.
  ///   - time: When, on the touches' clock.
  ///   - scrolls: Whether two fingers may scroll the Mac.
  mutating func sampled(middle: CGPoint, spread: CGFloat, at time: Duration, scrolls: Bool = true) {
    lift.add(FingerSample(point: middle, time: time))
    latest = spread
    guard let landing else {
      self.landing = (middle, spread)
      pairedAt = time
      settledSpread = spread
      return
    }
    // A fingertip just landed still flattens on the glass, shifting where it reads: one iPhone trial told a scroll a
    // pinch 21 ms after landing, its two fingers 71 points apart. Until the pair settles, as the count of fingers does
    // (``FingerCount/settle``), their spread tells no pinch, and counts from where it settled; their travel tells a
    // scroll at once, and the picture's zoom leans from their landing, so neither waits.
    let settling = time - pairedAt <= FingerCount.settle
    if settling {
      settledSpread = spread
    }
    guard pinches == nil, landing.spread > 0, settledSpread > 0 else {
      return
    }
    let moved = scrolls ? hypot(middle.x - landing.middle.x, middle.y - landing.middle.y) / Self.travel : .zero
    let spreads = abs(spread / landing.spread - 1) / Self.spread
    leaning = leaning || spreads >= Self.lean && spreads > moved
    let tells = settling ? .zero : abs(spread / settledSpread - 1) / Self.spread
    if max(moved, tells) >= 1 {
      pinches = tells > moved
    }
  }

  /// How fast the fingers went as they lifted, from their own last samples.
  ///
  /// - Parameter time: When they lifted, on the touches' clock.
  /// - Returns: Their speed, in the stage's points a second.
  func speed(at time: Duration) -> CGPoint {
    lift.speed(at: time)
  }

  /// The fingers began to move, having landed in Notification Center's band at the right edge or not: from the band
  /// they never pinch.
  ///
  /// - Parameter rightEdge: Whether they landed in the band.
  mutating func began(rightEdge: Bool) {
    travel = .zero
    held = .zero
    state = .idle
    fromRightEdge = rightEdge && pinches != true
    if fromRightEdge {
      pinches = false
    }
  }

  /// The fingers moved by `translation` since the last.
  ///
  /// - Parameters:
  ///   - translation: The movement, in the stage's points.
  ///   - acts: Whether the count of fingers has settled at two; until it has, nothing begins.
  /// - Returns: The steps.
  mutating func moved(by translation: CGPoint, acts: Bool) -> [Step] {
    travel = CGPoint(x: travel.x + translation.x, y: travel.y + translation.y)
    switch state {
    case .swipe:
      return [.swipeMoved(travel)]
    case .scrolling:
      let caught = caughtUp()
      return [.scroll(CGPoint(x: translation.x + caught.x, y: translation.y + caught.y), .changed)]
    case .idle:
      return acts ? begun() : []
    case .ended:
      return []
    }
  }

  /// The fingers began to pan the picture before they spread: they never pinch while they stay down.
  mutating func panned() {
    if pinches == nil {
      pinches = false
    }
  }

  /// A third finger landed: nothing more of these two goes.
  ///
  /// - Returns: The steps: the swipe or the scroll under way ends, the scroll where it is, to coast nowhere.
  mutating func thirdFinger() -> [Step] {
    defer { state = .ended }
    held = .zero
    return ended(cancelled: false)
  }

  /// The fingers lifted, or their pan was cancelled or failed.
  ///
  /// - Parameters:
  ///   - cancelled: Whether it was cancelled or failed rather than lifted.
  ///   - acts: Whether the count of fingers is theirs; fingers that moved and lifted before it settled begin and end
  ///     what they made as they lift, so a quick flick isn't lost.
  /// - Returns: The steps: the swipe or the scroll under way ends, a lifted scroll's held travel gone first.
  mutating func lifted(cancelled: Bool, acts: Bool) -> [Step] {
    defer {
      state = .idle
      travel = .zero
      held = .zero
      fromRightEdge = false
    }
    let late = state == .idle && acts && !cancelled ? begun() : []
    if cancelled {
      held = .zero
    }
    return late + ended(cancelled: cancelled)
  }

  // What the fingers begin, their count settled: Notification Center's swipe from its band, else a scroll once their
  // samples show it, its first step a share of all they moved and the rest held to catch up.
  private mutating func begun() -> [Step] {
    if fromRightEdge {
      state = .swipe
      return [.swipeBegan, .swipeMoved(travel)]
    }
    guard pinches == false else {
      return []
    }
    state = .scrolling
    held = travel
    return [.scroll(caughtUp(), .began)]
  }

  // The share of the held travel that goes with this step, all of what is left once little is.
  private mutating func caughtUp() -> CGPoint {
    let share = hypot(held.x, held.y) * Self.catchUp < Self.leastHeld ? 1 : Self.catchUp
    let caught = CGPoint(x: held.x * share, y: held.y * share)
    held = CGPoint(x: held.x - caught.x, y: held.y - caught.y)
    return caught
  }

  // The swipe or the scroll under way ends: a lifted scroll's held travel goes first.
  private mutating func ended(cancelled: Bool) -> [Step] {
    switch state {
    case .swipe:
      return [.swipeEnded]
    case .scrolling:
      let rest = held
      held = .zero
      let catches = rest == .zero ? [] : [Step.scroll(rest, .changed)]
      return catches + [.scroll(.zero, cancelled ? .cancelled : .ended)]
    case .idle, .ended:
      return []
    }
  }
}
