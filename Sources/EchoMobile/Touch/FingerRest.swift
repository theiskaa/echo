import CoreGraphics

/// A finger resting on Trackpad mode's pad holds the pointer still. A finger that has stayed within ``margin`` of one
/// place for ``settle`` rests there: its small wobble moves nothing, and the moment it goes past the margin all it went
/// since the pointer last moved goes at once, so slow motion builds up and always gets through, and nothing is lost or
/// counted twice, with the time it took, so its speed is read over the whole rest rather than its last step. A finger
/// still moving passes every step. No contact's size is read. Pure.
nonisolated struct FingerRest {
  /// How far a resting finger may wobble and move nothing, in points on the glass. Unmeasured: a device's wobble at a
  /// rest is in the trackpad's measured lines. Trials weigh 0.3, 0.5 and 1.
  static let margin: CGFloat = 0.5
  /// How long a finger stays within the margin before it rests. Unmeasured: three refreshes at 60 Hz. Trials weigh 30,
  /// 50 and 80 ms.
  static let settle = Duration.milliseconds(50)

  // Where and since when the finger has stayed within the margin.
  private var anchor: FingerSample?
  // Its travel since the pointer last moved, held while it rests, and when the pointer last moved.
  private var held = CGPoint.zero
  private var passed: Duration?
  private var resting = false

  /// The widest a resting finger wobbled from its place since it began, in points on the glass, for a debug build's
  /// log.
  private(set) var wobble: CGFloat = .zero

  /// The finger begins to move the pointer, here.
  ///
  /// - Parameter sample: Where and when.
  mutating func began(at sample: FingerSample) {
    self = FingerRest()
    anchor = sample
    passed = sample.time
  }

  /// The finger moved by `step`, to `sample`.
  ///
  /// - Parameters:
  ///   - step: Its travel since the last sample, in points on the glass.
  ///   - sample: Where and when it is now.
  /// - Returns: The travel that moves the pointer, all it went since the pointer last moved, and how long that took;
  ///   nil while it rests.
  mutating func moved(by step: CGPoint, to sample: FingerSample) -> (travel: CGPoint, span: Duration)? {
    held = CGPoint(x: held.x + step.x, y: held.y + step.y)
    guard let anchor else {
      self.anchor = sample
      return taken(at: sample.time)
    }
    let away = hypot(sample.point.x - anchor.point.x, sample.point.y - anchor.point.y)
    guard away <= Self.margin else {
      self.anchor = sample
      resting = false
      return taken(at: sample.time)
    }
    if !resting, sample.time - anchor.time >= Self.settle {
      resting = true
    }
    guard resting else {
      return taken(at: sample.time)
    }
    wobble = max(wobble, away)
    return nil
  }

  // The travel held so far goes, with the time since the pointer last moved, and none is held after.
  private mutating func taken(at time: Duration) -> (travel: CGPoint, span: Duration) {
    defer {
      held = .zero
      passed = time
    }
    return (held, passed.map { time - $0 } ?? .zero)
  }
}
