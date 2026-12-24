import EchoLink
import Synchronization

extension SealCounter {
  /// A counter that lives only in memory, for tests; it starts at zero.
  ///
  /// - Returns: The counter.
  public static func unsaved() -> SealCounter {
    let value = Mutex<UInt64>(0)
    return SealCounter(read: { value.withLock { $0 } }, write: { new in value.withLock { $0 = new } })
  }
}
