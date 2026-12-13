import CoreGraphics

/// Which of the fingers' gestures acts on the picture, as fingers land, move and lift. Each gesture of one finger count
/// has a recognizer of its own, and those of different counts recognize beside one another, so none fails another;
/// which of them acts is decided here, by how many fingers are down (``FingerCount``). Until the count has settled a
/// gesture holds what it would send: one more finger drops it, and the gesture is the larger count's; none, and it goes
/// at once, a scroll and Trackpad mode's pointer starting with all their fingers moved meanwhile. A finger landing
/// later takes over the same way, ending cleanly what fewer fingers had under way: a scroll with no coast, the
/// pointer's move, a hold's drag where its finger last was, two fingers' pan of the picture. Fewer fingers never take
/// it back: nothing of a smaller count goes until every finger has lifted, so a finger lifting early from three
/// scrolls, coasts and pinches nothing, and no tap is read as a smaller count's. Three fingers' swipe is measured from
/// where they were as the third landed. Pure.
nonisolated struct FingerGestures {
  /// What goes, for the stage to carry out.
  enum Step: Equatable {
    /// Trackpad mode's pointer begins to move, by this travel on the glass.
    case pointerBegan(CGPoint)
    /// It moves on, by this travel.
    case pointerMoved(CGPoint)
    /// The finger lifted soon, never having gone past a tap's slack: a tap, at the pointer.
    case pointerTapped
    /// The finger moving it lifted, or another joined it.
    case pointerEnded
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

  private var count = FingerCount()
  private var pan = TwoFingerPan()
  // One finger's travel kept while the count settles or within a tap's slack, and whether Trackpad mode's pointer moves
  // by it yet.
  private var pointerHeld = CGPoint.zero
  private var pointerMoves = false
  // The edge a finger swiped in from, kept while the count settles.
  private var edge: CGPoint?
  // Whether three fingers swipe, and how far the fingers' middle has travelled since the count last grew.
  private var swipes = false
  private var travel = CGPoint.zero
  // How many fingers hold a button down, while a hold does.
  private var holding: Int?
  // When the first finger landed, which a tap that slid a little is timed from.
  private var firstLanded = Duration.zero

  /// How many fingers are down.
  var fingersDown: Int {
    count.down
  }

  /// A finger landed.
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
    return fewer.map { takeOver(from: $0) } ?? []
  }

  /// A finger lifted, or its touch was cancelled: once every finger has, the next two decide afresh whether they pinch.
  ///
  /// - Parameter time: When, on the touches' clock.
  mutating func lifted(at time: Duration) {
    count.lifted(at: time)
    if count.down == .zero {
      pan.pinchEnded()
    }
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

  /// One finger moved in Trackpad mode.
  ///
  /// - Parameters:
  ///   - delta: Its travel since the last, in points on the glass.
  ///   - time: When, on the touches' clock.
  /// - Returns: The steps: once the count has settled at one, the pointer begins to move as the finger goes past a
  ///   tap's slack, by all it travelled past it, so a quick slide doesn't jump; or, once the touch has lasted longer
  ///   than a tap, by all it travelled, so a slow nudge moves it as far as the finger went. It moves on after.
  mutating func pointerPanned(by delta: CGPoint, at time: Duration) -> [Step] {
    switch count.standing(of: 1) {
    case .passed:
      return []
    case .settling:
      pointerHeld = CGPoint(x: pointerHeld.x + delta.x, y: pointerHeld.y + delta.y)
      return []
    case .acts:
      guard !pointerMoves else {
        return [.pointerMoved(delta)]
      }
      let whole = CGPoint(x: pointerHeld.x + delta.x, y: pointerHeld.y + delta.y)
      guard let moved = begins(whole, at: time) else {
        pointerHeld = whole
        return []
      }
      pointerHeld = .zero
      pointerMoves = true
      return [.pointerBegan(moved)]
    }
  }

  /// The finger moving Trackpad mode's pointer lifted, or its pan was cancelled.
  ///
  /// - Parameters:
  ///   - travel: Its travel since the last, which a lift's own reading may carry, in points on the glass.
  ///   - cancelled: Whether it was cancelled rather than lifted.
  ///   - time: When, on the touches' clock.
  /// - Returns: The steps: the move ends where the finger lifted, its last travel moved first; a finger that moved
  ///   past a tap's slack and lifted before the count settled moves the pointer by all it travelled past the slack as
  ///   it lifts; one that never went past it is a tap, which the pan took from the tap's own gesture, if it lifted
  ///   within a tap's time, and otherwise moves the pointer by all it travelled.
  mutating func pointerPanEnded(by travel: CGPoint, cancelled: Bool, at time: Duration) -> [Step] {
    defer {
      pointerHeld = .zero
      pointerMoves = false
    }
    if pointerMoves {
      return travel == .zero || cancelled ? [.pointerEnded] : [.pointerMoved(travel), .pointerEnded]
    }
    guard !cancelled, count.standing(of: 1) == .acts else {
      return []
    }
    pointerHeld = CGPoint(x: pointerHeld.x + travel.x, y: pointerHeld.y + travel.y)
    guard let moved = begins(pointerHeld, at: time) else {
      return [.pointerTapped]
    }
    return [.pointerBegan(moved), .pointerEnded]
  }

  // How far the pointer begins to move for one finger that has travelled `travel` by `time`: while the touch may still
  // be a tap, by what it travelled past a tap's slack, and not at all within it; once it has lasted longer than a tap,
  // by all it travelled, so a longer first move never moves the pointer less than a shorter one.
  private func begins(_ travel: CGPoint, at time: Duration) -> CGPoint? {
    taps(at: time) ? Self.pastSlack(travel) : travel
  }

  // Whether a touch of one finger that never went past a tap's slack is still a tap at `time`.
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
  /// - Returns: The steps: their swipe or scroll begins with all they moved, once the count has settled at two.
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
  /// two fingers may scroll it or a third may join them, so it zooms only once the count has settled at two
  /// (``FingerCount``, 50 ms after the second landed) and the fingers spread before they travelled
  /// (``TwoFingerPan``); the zoom then counts from their landing, so what they spread meanwhile is not lost.
  ///
  /// - Parameters:
  ///   - scale: How far, as a share of their first distance.
  ///   - controlling: Whether the person controls the Mac.
  /// - Returns: Whether it does.
  mutating func pinched(_ scale: CGFloat, controlling: Bool) -> Bool {
    guard controlling else {
      return count.standing(of: 2) != .passed
    }
    return count.standing(of: 2) == .acts && pan.pinched(scale)
  }

  /// Two fingers began to pan the picture: they pan it to their lift, and their spread zooms nothing.
  mutating func picturePanned() {
    pan.panned()
  }

  /// The pinch ended.
  mutating func pinchEnded() {
    pan.pinchEnded()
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
      if pointerMoves {
        pointerMoves = false
        steps.append(.pointerEnded)
      }
      pointerHeld = .zero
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
