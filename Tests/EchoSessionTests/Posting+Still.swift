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

  private static func still(unlocked: Bool) -> Posting {
    let (locks, unlock) = AsyncStream<Bool>.makeStream()
    if unlocked {
      unlock.yield(false)
    }
    return Posting(
      post: { _ in },
      show: { _ in },
      mayControl: { true },
      point: { _, _ in nil },
      drop: { _, _ in false },
      copied: { _ in nil },
      again: {},
      copy: { _ in false },
      drags: .still,
      locks: locks,
      finish: { unlock.finish() }
    )
  }
}
