import Dispatch
import Synchronization

/// When a picture handed to the layer counts as landed, once: as the screen says it showed it, or, where the screen
/// never says, a while after the GPU finished drawing it. A drawable the system lets go of without showing it may
/// never say, and a reveal or a pace that waits for the word would then wait for good.
final class PictureLanding: Sendable {
  /// How long after the GPU finished a picture its landing waits for the screen to say: several refreshes at 60 Hz,
  /// where a picture shown is told within one or two.
  static let wait = DispatchTimeInterval.milliseconds(100)

  private let told = Mutex(false)
  private let landed: @Sendable (UInt64) -> Void

  /// A landing that tells `landed` once, with the host time it counts from.
  ///
  /// - Parameter landed: Told once, on no particular thread.
  init(_ landed: @escaping @Sendable (UInt64) -> Void) {
    self.landed = landed
  }

  /// The picture landed at `time`, in host nanoseconds, unless it already counted as landed.
  ///
  /// - Parameter time: When.
  func land(at time: UInt64) {
    let first = told.withLock { told in
      defer { told = true }
      return !told
    }
    if first {
      landed(time)
    }
  }

  /// The GPU finished the picture: it lands ``wait`` from now, at the time `now` reads then, unless the screen said
  /// first.
  ///
  /// - Parameter now: Reads host time, in nanoseconds.
  func finished(now: @escaping @Sendable () -> UInt64) {
    DispatchQueue.global(qos: .userInteractive).asyncAfter(deadline: .now() + Self.wait) { [self] in
      land(at: now())
    }
  }
}
