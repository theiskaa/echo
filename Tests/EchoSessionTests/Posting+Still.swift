@testable import EchoHost

extension Posting {
  /// Input that posts nothing and copies nothing: for a session tested for its control lane alone.
  static var still: Posting {
    let (locks, unlock) = AsyncStream<Bool>.makeStream()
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
