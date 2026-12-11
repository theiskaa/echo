import EchoUI

/// When a fold holds the picture's viewport: from a hinge update whose fold differs from the last, until the fold has
/// stayed the same for ``still`` and the room, if it changed meanwhile, for ``Motion/roomSettle``. A hinge keeps
/// sending updates at the same fold while it rests, so the hold ends on the fold staying, never on the updates
/// stopping. The first fold read, as the stage first shows, holds nothing, and with no hinge nothing holds. A fold
/// that comes back where it began holds too, and tells nothing at its end as the size never changed. Pure.
nonisolated struct FoldHold: Equatable {
  /// How a hinge is folded, as its status says; its angle is never read.
  enum Fold: Equatable {
    /// Closed, showing the outer display.
    case closed
    /// Partly open.
    case half
    /// Open as far as it goes.
    case open
  }

  /// How long a new fold stays before the viewport is told: a fold from open to half open on the Duo's simulator took
  /// about 0.3 s, with an update every 33 ms.
  static let still = Duration.milliseconds(300)

  // The fold last read; nil before the first, and with no hinge.
  private var fold: Fold?
  // When the hold ends, on the pane's stopwatch; nil while nothing has held yet.
  private var until: Duration?

  /// A hinge update: a fold that differs from the last holds the viewport until it has stayed ``still``.
  ///
  /// - Parameters:
  ///   - fold: The hinge's fold; nil once there is no hinge.
  ///   - time: When.
  mutating func hinge(_ fold: Fold?, at time: Duration) {
    defer { self.fold = fold }
    guard let fold, let last = self.fold, fold != last else {
      return
    }
    until = max(until ?? time, time + Self.still)
  }

  /// The room the picture has changed size: a hold under way waits for it to stay as it is.
  ///
  /// - Parameter time: When.
  mutating func roomChanged(at time: Duration) {
    if let until, time < until {
      self.until = max(until, time + Motion.roomSettle)
    }
  }

  /// How long the viewport is still held at `time`.
  ///
  /// - Parameter time: When.
  /// - Returns: How long; nil once nothing holds it.
  func left(at time: Duration) -> Duration? {
    guard let until, time < until else {
      return nil
    }
    return until - time
  }
}
