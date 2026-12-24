import EchoLink
import Foundation
import Synchronization

extension ListKeeping {
  /// A place that lives only in memory, for tests; it starts empty.
  ///
  /// - Returns: The place.
  public static func unsaved() -> ListKeeping {
    let kept = Mutex<Data?>(nil)
    return ListKeeping(
      read: {
        guard let data = kept.withLock({ $0 }) else {
          return .absent
        }
        return .found(data)
      },
      write: { data in kept.withLock { $0 = data } }
    )
  }
}
