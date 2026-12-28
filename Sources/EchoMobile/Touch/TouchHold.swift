import CoreGraphics

/// One finger's touch and hold in Touch mode, as a Mac with a touch screen reads it: once the finger has rested still
/// for the hold's wait nothing is pressed yet, and lifting it there right-clicks where it rests; moving it past a
/// hold's slack instead grabs, its primary button going down where it rested, and the drag follows the finger until the
/// lift drops it. Another finger joining, or the hold being cut short, right-clicks nothing, its mark going, and drops
/// a drag where it is. Pure.
nonisolated struct TouchHold {
  /// What goes, for the stage to carry out.
  enum Step: Equatable {
    /// A right click, where the finger rested, in the stage's points.
    case rightClick(CGPoint)
    /// The primary button goes down where the finger rested.
    case grab(CGPoint)
    /// The drag follows the finger here.
    case drag(CGPoint)
    /// The drag's button comes up where the finger last was, by the person's lift or cut short.
    case drop(byHand: Bool)
    /// The finger rested till its hold was cut short: nothing goes, and the hold's mark leaves the picture.
    case letGo
  }

  /// Where the hold stands.
  enum State: Equatable {
    /// No hold.
    case idle
    /// The finger rests here, a lift right-clicking.
    case still(CGPoint)
    /// The finger drags.
    case dragging
  }

  /// Where it stands now.
  private(set) var state = State.idle

  /// The hold's wait ran with the finger still: a lift right-clicks from now.
  ///
  /// - Parameter point: Where the finger rests, in the stage's points.
  mutating func held(at point: CGPoint) {
    state = .still(point)
  }

  /// The finger moved.
  ///
  /// - Parameters:
  ///   - point: Where it is, in the stage's points.
  ///   - slack: How far it may drift, in the stage's points, and still rest.
  /// - Returns: The steps: past the slack it grabs where it rested and drags to here; dragging, the drag follows it.
  mutating func moved(to point: CGPoint, slack: CGFloat) -> [Step] {
    switch state {
    case .idle:
      return []
    case .still(let rested):
      guard hypot(point.x - rested.x, point.y - rested.y) > slack else {
        return []
      }
      state = .dragging
      return [.grab(rested), .drag(point)]
    case .dragging:
      return [.drag(point)]
    }
  }

  /// The finger lifted.
  ///
  /// - Returns: The steps: a still finger right-clicks where it rested, and a drag drops.
  mutating func lifted() -> [Step] {
    defer { state = .idle }
    switch state {
    case .idle: return []
    case .still(let rested): return [.rightClick(rested)]
    case .dragging: return [.drop(byHand: true)]
    }
  }

  /// Another finger joined it, or it was cut short.
  ///
  /// - Returns: The steps: a drag drops, and a still finger is let go of and right-clicks nothing.
  mutating func ended() -> [Step] {
    defer { state = .idle }
    switch state {
    case .idle: return []
    case .still: return [.letGo]
    case .dragging: return [.drop(byHand: false)]
    }
  }
}
