import CoreGraphics

/// Which of the fingers' gestures acts on the picture, as fingers land, move and lift. Each gesture of one finger count
/// has a recognizer of its own, and those of different counts recognize beside one another, so none fails another;
/// which of them acts is decided here, by how many fingers are down (``FingerCount``). Until the count has settled a
/// gesture holds what it would send: one more finger drops it, and the gesture is the larger count's; none, and it goes
/// at once, a scroll and Touch mode's slide starting with all their fingers moved meanwhile. A finger landing later
/// takes over the same way, ending cleanly what fewer fingers had under way: a scroll with no coast, the slide, a
/// hold's drag where its finger last was, two fingers' pan of the picture. Fewer fingers never take
/// it back: nothing of a smaller count goes until every finger has lifted, so a finger lifting early from three
/// scrolls, coasts and pinches nothing, and no tap is read as a smaller count's. Three fingers' swipe is measured from
/// where they were as the third landed. Pure.
nonisolated struct FingerGestures {
  /// What goes, for the stage to carry out.
  enum Step: Equatable {
    /// Touch mode's slide begins, by this travel on the glass.
    case slideBegan(CGPoint)
    /// It moves on, by this travel.
    case slideMoved(CGPoint)
    /// The finger lifted soon, never having gone past a tap's slack: a tap.
    case slideTapped
    /// The sliding finger lifted, or another joined it.
    case slideEnded
    /// The Mac's pointer goes to the edge a finger swiped in from: the edge's point, in the picture's own points.
    case edge(CGPoint)
    /// Two fingers' step: Notification Center's swipe, or the Mac's scroll.
    case two(TwoFingerPan.Step)
    /// Three fingers began a system swipe.
    case swipeBegan
    /// The three have travelled this far since the third landed, in the window's points.
    case swipeMoved(CGPoint)
    /// Their swipe ended.
    case swipeEnded
    /// A hold's drag ends where its finger last was, as another finger joined it.
    case holdEnded
    /// The picture's own pan under two fingers ends, as a third joined them.
    case pictureScrollEnded
  }

  /// Two fingers that moved less than this, in points, may be a tap that slipped: twice what tells a scroll, so one
  /// that only just became a scroll counts. Unmeasured.
  private static let slip: CGFloat = 20
  /// Two fingers that lifted faster than this, in points a second, flicked, however little they moved: 16 points in
  /// 80 ms, a light flick's. Unmeasured.
  private static let flick: CGFloat = 200

  private var count = FingerCount()
  private var pan = TwoFingerPan()
  // One finger's travel kept while the count settles or within a tap's slack, and whether the slide moves by it yet.
  private var slideHeld = CGPoint.zero
  private var slides = false
  // The edge a finger swiped in from, kept while the count settles.
  private var edge: CGPoint?
  // Whether three fingers swipe, and how far the fingers' middle has travelled since the count last grew.
  private var swipes = false
  private var travel = CGPoint.zero
  // How many fingers hold a button down, while a hold does.
  private var holding: Int?
  // When the first finger landed, which a tap that slid a little is timed from.
  private var firstLanded = Duration.zero
  // When a finger last lifted, on the touches' clock.
  private var lastLifted = Duration.zero

  /// How many fingers are down.
  var fingersDown: Int {
    count.down
  }

  /// A finger landed: a second beside the first makes a pair, read afresh from its next sample.
  ///
  /// - Parameter time: When, on the touches' clock.
  /// - Returns: The steps: what fewer fingers had under way ends, as this one makes more.
  mutating func landed(at time: Duration) -> [Step] {
    let first = count.down == .zero
    let fewer = count.landed(at: time)
    if first {
      firstLanded = time
    }
    if first || fewer != nil {
      travel = .zero
    }
    if count.down == 2 {
      pan.paired()
    }
    return fewer.map { takeOver(from: $0) } ?? []
  }

  /// Two fingers alone are down here, as they land and move: their samples decide whether they pinch or scroll.
  ///
  /// - Parameters:
  ///   - middle: Their middle, in the stage's points.
  ///   - spread: The distance between them, in points.
  ///   - time: When, on the touches' clock.
  ///   - scrolls: Whether two fingers may scroll the Mac here: where they can't, only their spread decides.
  mutating func paired(middle: CGPoint, spread: CGFloat, at time: Duration, scrolls: Bool) {
    guard count.down == 2, count.standing(of: 2) != .passed else {
      return
    }
    pan.sampled(middle: middle, spread: spread, at: time, scrolls: scrolls)
  }

  /// Whether the two fingers down were read as a pinch, or as a scroll; nil until their samples decide.
  var twoPinch: Bool? {
    pan.pinches
  }

  /// How fast two fingers went as they lifted, from their own last samples and the time a finger last lifted, which
  /// their scroll's coast starts from.
  ///
  /// - Returns: Their speed, in the stage's points a second.
  func twoSpeed() -> CGPoint {
    pan.speed(at: lastLifted)
  }

  /// Whether two fingers that scrolled and lifted were likely a tap that slipped: down no longer than a tap, moved
  /// little further than what tells a scroll, and lifted with no flick.
  var twoSlipped: Bool {
    let speed = twoSpeed()
    return taps(at: lastLifted) && hypot(travel.x, travel.y) < Self.slip && hypot(speed.x, speed.y) < Self.flick
  }

  /// A finger lifted, or its touch was cancelled.
  ///
  /// - Parameter time: When, on the touches' clock.
  mutating func lifted(at time: Duration) {
    count.lifted(at: time)
    lastLifted = time
  }

  /// The fingers moved.
  ///
  /// - Parameters:
  ///   - delta: How far their middle moved since the last, in the window's points.
  ///   - time: When, on the touches' clock.
  mutating func travelled(by delta: CGPoint, at time: Duration) {
    count.moved(at: time)
    travel = CGPoint(x: travel.x + delta.x, y: travel.y + delta.y)
  }

  /// How far one finger slid from where it landed, in the window's points, with no other down since; nil within a tap's
  /// slack.
  var loneSlide: CGPoint? {
    count.most == 1 && hypot(travel.x, travel.y) > StageGesture.tapSlack ? travel : nil
  }

  /// Whether a tap of `fingers` acts: only as the count they reached, so two fingers that land a moment apart never
  /// tap as one first.
  ///
  /// - Parameter fingers: How many fingers tapped.
  /// - Returns: Whether it acts.
  func taps(_ fingers: Int) -> Bool {
    count.standing(of: fingers) == .acts
  }

  /// A hold of `fingers` ran its wait: whether its button goes down, as no more fingers were down since.
  ///
  /// - Parameter fingers: How many fingers hold.
  /// - Returns: Whether it presses.
  mutating func holdPressed(_ fingers: Int) -> Bool {
    guard count.standing(of: fingers) != .passed else {
      return false
    }
    holding = fingers
    return true
  }

  /// The hold's fingers lifted, or it ended.
  mutating func holdLifted() {
    holding = nil
  }

  /// One finger slid in Touch mode.
  ///
  /// - Parameters:
  ///   - delta: Its travel since the last, in points on the glass.
  ///   - time: When, on the touches' clock.
  /// - Returns: The steps: once the count has settled at one, the slide begins as the finger goes past a tap's slack,
  ///   by all it travelled past it, so a quick slide doesn't jump; or, once the touch has lasted longer than a tap, by
  ///   all it travelled. It moves on after.
  mutating func slid(by delta: CGPoint, at time: Duration) -> [Step] {
    switch count.standing(of: 1) {
    case .passed:
      return []
    case .settling:
      slideHeld = CGPoint(x: slideHeld.x + delta.x, y: slideHeld.y + delta.y)
      return []
    case .acts:
      guard !slides else {
        return [.slideMoved(delta)]
      }
      let whole = CGPoint(x: slideHeld.x + delta.x, y: slideHeld.y + delta.y)
      guard let moved = begins(whole, at: time) else {
        slideHeld = whole
        return []
      }
      slideHeld = .zero
      slides = true
      return [.slideBegan(moved)]
    }
  }

  /// The sliding finger lifted, or its pan was cancelled.
  ///
  /// - Parameters:
  ///   - travel: Its travel since the last, which a lift's own reading may carry, in points on the glass.
  ///   - cancelled: Whether it was cancelled rather than lifted.
  ///   - time: When, on the touches' clock.
  /// - Returns: The steps: the slide ends where the finger lifted, its last travel moved first; a finger that moved
  ///   past a tap's slack and lifted before the count settled slides by all it travelled past the slack as it lifts;
  ///   one that never went past it is a tap, which the pan took from the tap's own gesture, if it lifted within a
  ///   tap's time, and otherwise slides by all it travelled.
  mutating func slideEnded(by travel: CGPoint, cancelled: Bool, at time: Duration) -> [Step] {
    defer {
      slideHeld = .zero
      slides = false
    }
    if slides {
      return travel == .zero || cancelled ? [.slideEnded] : [.slideMoved(travel), .slideEnded]
    }
    guard !cancelled, count.standing(of: 1) == .acts else {
      return []
    }
    slideHeld = CGPoint(x: slideHeld.x + travel.x, y: slideHeld.y + travel.y)
    guard let moved = begins(slideHeld, at: time) else {
      return [.slideTapped]
    }
    return [.slideBegan(moved), .slideEnded]
  }

  // How far the slide begins for one finger that has travelled `travel` by `time`: while the touch may still
  // be a tap, by what it travelled past a tap's slack, and not at all within it; once it has lasted longer than a tap,
  // by all it travelled, so a longer first move never slides less than a shorter one.
  private func begins(_ travel: CGPoint, at time: Duration) -> CGPoint? {
    taps(at: time) ? Self.pastSlack(travel) : travel
  }

  // Whether the touch, at `time`, has lasted no longer than a tap.
  private func taps(at time: Duration) -> Bool {
    time - firstLanded < StageGesture.tapTime
  }

  // A finger's travel past a tap's slack, in its own direction; nil while it is within it.
  private static func pastSlack(_ travel: CGPoint) -> CGPoint? {
    let length = hypot(travel.x, travel.y)
    guard length > StageGesture.tapSlack else {
      return nil
    }
    let share = (length - StageGesture.tapSlack) / length
    return CGPoint(x: travel.x * share, y: travel.y * share)
  }

  /// One finger swiped in from an edge of the picture.
  ///
  /// - Parameter point: The edge's point, in the picture's own points.
  /// - Returns: The steps: the pointer goes there, now if the count has settled at one.
  mutating func edgeSwiped(to point: CGPoint) -> [Step] {
    switch count.standing(of: 1) {
    case .passed:
      return []
    case .settling:
      edge = point
      return []
    case .acts:
      return [.edge(point)]
    }
  }

  /// The finger that swiped in from an edge moved on, lifted, or its pan was cancelled.
  ///
  /// - Parameter cancelled: Whether it was cancelled.
  /// - Returns: The steps: the pointer goes to the edge kept, once the count has settled at one.
  mutating func edgeSwipeMoved(cancelled: Bool) -> [Step] {
    guard let point = edge, !cancelled, count.standing(of: 1) == .acts else {
      if cancelled {
        edge = nil
      }
      return []
    }
    edge = nil
    return [.edge(point)]
  }

  /// Two fingers began to move, having landed in Notification Center's band at the right edge or not.
  ///
  /// - Parameter rightEdge: Whether they landed in the band.
  mutating func twoBegan(rightEdge: Bool) {
    pan.began(rightEdge: rightEdge)
  }

  /// Two fingers moved.
  ///
  /// - Parameter delta: Their middle's travel since the last, in the stage's points.
  /// - Returns: The steps: their swipe begins with all they moved, or their scroll with a share of it and the rest
  ///   caught up after, once the count has settled at two.
  mutating func twoMoved(by delta: CGPoint) -> [Step] {
    let standing = count.standing(of: 2)
    guard standing != .passed else {
      return []
    }
    return pan.moved(by: delta, acts: standing == .acts)
      .map(Step.two)
  }

  /// Two fingers lifted, or their pan was cancelled.
  ///
  /// - Parameter cancelled: Whether it was cancelled rather than lifted.
  /// - Returns: The steps: what they had under way ends.
  mutating func twoLifted(cancelled: Bool) -> [Step] {
    pan.lifted(cancelled: cancelled, acts: count.standing(of: 2) == .acts)
      .map(Step.two)
  }

  /// Two fingers spread or closed: whether the pinch zooms the picture. While the person watches, two fingers do
  /// nothing else, so it zooms from their first spread, unless a third finger was down. While they control the Mac,
  /// two fingers may scroll it or a third may join them, but the zoom is the picture's alone and sends nothing, so it
  /// starts as soon as their own samples lean to a pinch (``TwoFingerPan/leans``), before the count of fingers has
  /// settled (``FingerCount``); told a scroll after, or passed by a third finger, it is given back. The zoom counts
  /// from their landing, so what they spread meanwhile is not lost.
  ///
  /// - Parameter controlling: Whether the person controls the Mac.
  /// - Returns: Whether it does.
  func pinches(controlling: Bool) -> Bool {
    guard count.standing(of: 2) != .passed else {
      return false
    }
    return !controlling || pan.leans
  }

  /// Whether a zoom the two fingers made is given back as they are found no pinch: while they control the Mac, until
  /// their own samples told a pinch; while the person watches, two fingers do nothing else, so it never is.
  ///
  /// - Parameter controlling: Whether the person controls the Mac.
  /// - Returns: Whether it is.
  func givesBackPinch(controlling: Bool) -> Bool {
    controlling && pan.pinches != true
  }

  /// Whether the picture's pinch follows the fingers at this step: while they move, as ``pinches(controlling:)`` says;
  /// as they end, only where its zoom is kept, so one they leaned to but never told a pinch, lifted before their
  /// samples could, is given back rather than kept.
  ///
  /// - Parameters:
  ///   - controlling: Whether the person controls the Mac.
  ///   - ends: Whether the pinch ended, was cancelled or failed.
  /// - Returns: Whether it does.
  func pinchFollows(controlling: Bool, ends: Bool) -> Bool {
    ends ? !givesBackPinch(controlling: controlling) : pinches(controlling: controlling)
  }

  /// Where the two fingers landed, their middle in the stage's points, and how far they have spread since, as a share
  /// of their first distance, which a pinch counts from; nil before their first sample.
  var pinchSince: (landed: CGPoint, spread: CGFloat)? {
    pan.spreadSince
  }

  /// Two fingers began to pan the picture: they pan it to their lift, and their spread zooms nothing.
  mutating func picturePanned() {
    pan.panned()
  }

  /// Three fingers moved.
  ///
  /// - Returns: The steps: their swipe, by their travel since the third landed, once the count has settled at three.
  mutating func threeMoved() -> [Step] {
    guard count.standing(of: StageGesture.systemFingers) == .acts else {
      return []
    }
    var steps: [Step] = []
    if !swipes {
      swipes = true
      steps.append(.swipeBegan)
    }
    steps.append(.swipeMoved(travel))
    return steps
  }

  /// Three fingers lifted, or their pan was cancelled.
  ///
  /// - Parameter cancelled: Whether it was cancelled rather than lifted.
  /// - Returns: The steps: the swipe ends; fingers that swiped and lifted before the count settled swipe as they
  ///   lift.
  mutating func threeLifted(cancelled: Bool) -> [Step] {
    var steps = cancelled ? [] : threeMoved()
    if swipes {
      swipes = false
      steps.append(.swipeEnded)
    }
    return steps
  }

  // Another finger made more than `fewer`: what those had under way ends, and what they held is dropped.
  private mutating func takeOver(from fewer: Int) -> [Step] {
    var steps: [Step] = []
    if holding == fewer {
      holding = nil
      steps.append(.holdEnded)
    }
    switch fewer {
    case 1:
      if slides {
        slides = false
        steps.append(.slideEnded)
      }
      slideHeld = .zero
      edge = nil
    case 2:
      steps += pan.thirdFinger()
        .map(Step.two)
      steps.append(.pictureScrollEnded)
    default:
      if swipes {
        swipes = false
        steps.append(.swipeEnded)
      }
    }
    return steps
  }
}
