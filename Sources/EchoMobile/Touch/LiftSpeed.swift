import CoreGraphics

/// How fast fingers went as they lifted, read from their own last samples at their own times rather than a gesture's
/// estimate: how far they went over the last ``window`` before the lift, over the time from where that travel began
/// to the lift, so fingers that slowed or stopped before they lifted lift slow, and fingers that rested through the
/// whole window lift still. Pure.
nonisolated struct LiftSpeed {
  /// How far back from the lift the samples count. Unmeasured: three to six touch frames. Trials weigh 32, 50 and
  /// 80 ms.
  static let window = Duration.milliseconds(50)

  private var samples: [FingerSample] = []

  /// The fingers were here.
  ///
  /// - Parameter sample: Where and when, the middle of the fingers.
  mutating func add(_ sample: FingerSample) {
    samples.append(sample)
    // One sample older than the window is kept, where the window's travel begins.
    while samples.count > 2, samples[1].time <= sample.time - Self.window {
      samples.removeFirst()
    }
  }

  /// How fast they went as they lifted.
  ///
  /// - Parameter time: When they lifted, on the touches' clock.
  /// - Returns: Their speed, in points a second; none with no sample within the window.
  func speed(at time: Duration) -> CGPoint {
    let start = time - Self.window
    guard let last = samples.last, last.time > start else {
      return .zero
    }
    let from = samples.last { $0.time <= start } ?? samples.first ?? last
    let seconds = (time - from.time) / .seconds(1)
    guard seconds > 0 else {
      return .zero
    }
    return CGPoint(x: (last.point.x - from.point.x) / seconds, y: (last.point.y - from.point.y) / seconds)
  }
}
