import Dispatch
import Synchronization

/// When a picture handed to the layer counts as landed, once: as the screen says it showed it, or, where the screen
/// never says, a while after the GPU finished drawing it. A drawable the system lets go of without showing it may
/// never say, and a reveal or a pace that waits for the word would then wait for good.
final class PictureLanding: Sendable {
  /// Runs work once the wait is over.
  typealias Later = @Sendable (_ work: @escaping @Sendable () -> Void) -> Void

  /// How long after the GPU finished a picture its landing waits for the screen to say: several refreshes at 60 Hz,
  /// where a picture shown is told within one or two.
  static let wait = DispatchTimeInterval.milliseconds(100)

  /// Runs work ``wait`` from now, on a global queue.
  static let afterWait: Later = { work in
    DispatchQueue.global(qos: .userInteractive)
      .asyncAfter(deadline: .now() + wait, execute: work)
  }

  // Who is told, until they were, and whether the GPU failed the picture. They hold the picture, which so goes as it
  // lands and not at the wait's end: at 60 a second that kept five more, 23 MB each at 3456 × 2234.
  private let state: Mutex<(landed: (@Sendable (_ time: UInt64, _ drawn: Bool) -> Void)?, failed: Bool)>
  private let later: Later

  /// A landing that tells `landed` once, with the host time it counts from and whether the picture was drawn: not
  /// when the GPU failed it, whose drawable holds no picture of it.
  ///
  /// - Parameters:
  ///   - later: Runs the landing once the wait after the GPU finished the picture is over; ``afterWait`` unless said.
  ///   - landed: Told once, on no particular thread.
  init(
    later: @escaping Later = PictureLanding.afterWait,
    _ landed: @escaping @Sendable (_ time: UInt64, _ drawn: Bool) -> Void
  ) {
    self.later = later
    state = Mutex((landed, false))
  }

  /// The picture landed at `time`, in host nanoseconds, unless it already counted as landed.
  ///
  /// - Parameter time: When.
  func land(at time: UInt64) {
    let (landed, failed) = state.withLock { state in
      defer { state.landed = nil }
      return state
    }
    landed?(time, !failed)
  }

  /// The GPU finished the picture, or failed it: it lands after the wait, at the time `now` reads then, unless the
  /// screen said first.
  ///
  /// - Parameters:
  ///   - drew: Whether the GPU drew it.
  ///   - now: Reads host time, in nanoseconds.
  func finished(drew: Bool, now: @escaping @Sendable () -> UInt64) {
    if !drew {
      state.withLock { $0.failed = true }
    }
    later { [self] in
      land(at: now())
    }
  }
}
