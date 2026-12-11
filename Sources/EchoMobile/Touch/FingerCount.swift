/// How many fingers make the gesture under way on the picture, from the first finger's landing until every finger has
/// lifted. Real fingers never land in the same frame, so the count settles before anything of a gesture goes to the
/// Mac: for ``settle`` after the finger that last raised the count landed, a gesture of that many fingers waits,
/// holding what it would send, as one more finger may make the gesture another's. More fingers take over from fewer,
/// also long after, and fewer never take it back: once a count has been reached, nothing of a smaller count acts
/// until every finger has lifted, so a finger lifting early from three scrolls nothing. Counted by the touches' own
/// times. Pure.
nonisolated struct FingerCount {
  /// What a gesture of some fingers may do now.
  enum Standing: Equatable {
    /// The count may still grow: the gesture holds what it would send.
    case settling
    /// The fingers down are the gesture's, and no more are coming: it acts.
    case acts
    /// More fingers were down since the first landed: nothing of it goes until every finger has lifted.
    case passed
  }

  /// How long after a finger lands another may still join it as one gesture's. The fingers of one three-finger swipe
  /// landed 16 to 33 ms apart on an iPad Air, over the eight swipes logged whose third finger came late; 50 ms is three
  /// of its touch frames. A starting value, to be set by feel on the device.
  private static let settle = Duration.milliseconds(50)

  /// How many fingers are down.
  private(set) var down = 0
  /// The most fingers down at once since the first landed.
  private(set) var most = 0
  // When the finger that last raised the count landed, and the latest of the touches' times.
  private var raised = Duration.zero
  private var now = Duration.zero

  /// A finger landed.
  ///
  /// - Parameter time: When, on the touches' clock.
  /// - Returns: The count it takes over from, as it makes more fingers than were down since the first landed; nil
  ///   for a first finger, and for one that makes no more than there were.
  mutating func landed(at time: Duration) -> Int? {
    now = time
    if down == .zero {
      most = .zero
    }
    down += 1
    guard down > most else {
      return nil
    }
    let fewer = most
    most = down
    raised = time
    return fewer > .zero ? fewer : nil
  }

  /// A finger lifted, or its touch was cancelled.
  ///
  /// - Parameter time: When, on the touches' clock.
  mutating func lifted(at time: Duration) {
    now = time
    down = max(.zero, down - 1)
  }

  /// The fingers moved: time went on.
  ///
  /// - Parameter time: When, on the touches' clock.
  mutating func moved(at time: Duration) {
    now = time
  }

  /// What a gesture of `fingers` may do now: it acts once the count is its own and has settled, or every finger has
  /// lifted, as a tap's have when it is read.
  ///
  /// - Parameter fingers: How many fingers make the gesture.
  /// - Returns: Whether it waits, acts, or was passed by more fingers.
  func standing(of fingers: Int) -> Standing {
    guard fingers == most else {
      return .passed
    }
    return down == .zero || now - raised >= Self.settle ? .acts : .settling
  }
}
