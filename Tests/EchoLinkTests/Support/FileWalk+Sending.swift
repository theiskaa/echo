import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoLink

extension FileWalk {
  func dropOffer() throws -> FileOffer {
    try #require(
      FileOffer(purpose: .dropped, items: UInt32(items.count), bytes: bytes, name: roots.first ?? "")
    )
  }

  // Unless the test sets a pace, send without waiting between pieces and let the receiver end its direction.
  func send(
    _ opening: FileSending.Opening,
    on stream: SideStream<FileMessage>,
    from source: FileSource,
    pace: FileSending.Pace = SideStream<FileMessage>.unpaced(),
    cancelling: (@escaping @Sendable () -> Void) -> Void = { _ in },
    lingering: @escaping @Sendable () async -> Void = { try? await ManualClock.never(.seconds(1)) },
    progress: @escaping @Sendable (UInt64) -> Void = { _ in }
  ) async -> FileEnd {
    await FileSending.send(
      self,
      opening: opening,
      on: stream,
      source: source,
      pace: pace,
      cancelling: cancelling,
      lingering: lingering,
      progress: progress
    )
  }
}
