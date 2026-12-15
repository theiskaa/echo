import Dispatch
import EchoLink
import EchoTestSupport
import EchoViewer
import Synchronization

/// A picture sink that holds the render actor in every draw until let go, as a long decode or a drawable that never
/// comes does, and tells each draw's generation as it begins. Once let go, each draw lands at once. A class, as its
/// `Mutex` can't be copied.
final class HeldSink: Sendable {
  /// The generation of each draw, in order, told as the draw begins.
  let draws = Told<UInt32>()
  private let held = Mutex(true)
  private let released = DispatchSemaphore(value: 0)

  /// The sink to draw with.
  var sink: PictureSink {
    PictureSink { [self] _, tag, landed in
      draws.record(tag.generation)
      if held.withLock({ $0 }) {
        released.wait()
        released.signal()
      }
      landed(HostTime.now(), true)
      return true
    }
  }

  /// Lets the draw that waits go, and every draw after it.
  func letGo() {
    held.withLock { $0 = false }
    released.signal()
  }
}
