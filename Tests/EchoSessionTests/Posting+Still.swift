import EchoLink

@testable import EchoHost

extension Posting {
  /// Input that posts nothing and copies nothing: for a session tested for its control lane alone.
  static var still: Posting {
    still(unlocked: false)
  }

  /// Input that posts nothing and copies nothing, on a screen known to be unlocked: for a session tested for what it
  /// gives only then.
  static var unlocked: Posting {
    still(unlocked: true)
  }

  /// Input that posts nothing, and hands out what `copied` gives at each look at this Mac's clipboard.
  ///
  /// - Parameter copied: What was copied since the last look.
  /// - Returns: The input.
  static func still(copying copied: @escaping @Sendable () async -> ClipboardCopy?) -> Posting {
    still(unlocked: false, copied: copied)
  }

  private static func still(unlocked: Bool, copied: @escaping @Sendable () async -> ClipboardCopy? = { nil }) -> Posting
  {
    let (locks, unlock) = AsyncStream<LockNotice>.makeStream()
    if unlocked {
      unlock.yield(LockNotice(locked: false, number: 1))
    }
    return Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: copied,
      again: {},
      drags: .still,
      locks: locks,
      finish: { unlock.finish() }
    )
  }
}
