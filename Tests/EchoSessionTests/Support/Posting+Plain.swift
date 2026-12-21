import CoreGraphics
import EchoLink
import EchoWire
import Foundation

@testable import EchoHost

extension Posting {
  /// Input as a test of two sessions gives it: with no pointer shape read, no focus followed, and no action refused;
  /// `finish` lets go of everything, nothing is pasted, and nothing is left to clean up after.
  init(
    post: @escaping @Sendable (InputMessage) -> Void,
    copied: @escaping @Sendable () async -> ClipboardCopy? = { nil },
    locks: AsyncStream<LockNotice>,
    finish: @escaping @Sendable () async -> Void
  ) {
    self.init(
      post: { message in
        post(message)
        return (false, 0)
      },
      show: { _, _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: copied,
      again: {},
      paste: { _, _ in .couldntWrite },
      drags: .still,
      locks: locks,
      pointerShape: nil,
      follow: { _, _ in },
      look: { _, _ in },
      focuses: AsyncStream { $0.finish() },
      refusals: AsyncStream { $0.finish() },
      release: finish,
      finish: {}
    )
  }
}
