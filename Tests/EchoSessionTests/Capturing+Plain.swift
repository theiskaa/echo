import EchoLink
import EchoWire

@testable import EchoHost

extension Capturing {
  /// A screen as a test of two sessions gives it: one that hears no cap, never stops by itself, can't be kept, and
  /// starts without asking whether the viewer still wants what it starts.
  init(
    displays: @escaping @Sendable () async throws(HostError) -> Displays,
    start: @escaping @Sendable (Viewport) async throws(HostError) -> StreamStarted,
    acknowledged: @escaping @Sendable (FrameAck, UInt64) -> Void,
    probed: @escaping @Sendable (_ roundTrip: UInt64, _ oneWay: UInt64, _ at: UInt64) -> Void,
    dropped: @escaping @Sendable (UInt32) -> Void,
    blocked: @escaping @Sendable (_ at: UInt64) -> Void,
    sideSent: @escaping @Sendable (_ bytes: Int, _ at: UInt64) -> Void,
    keyFrame: @escaping @Sendable (_ generation: UInt32) -> Void,
    finish: @escaping @Sendable () async -> Void,
    frames: FrameQueue<EncodedFrame>,
    notices: AsyncStream<Notice>,
    displayChanges: AsyncStream<Void>
  ) {
    self.init(
      displays: displays,
      start: { viewport, _ async throws(HostError) in try await start(viewport) },
      acknowledged: acknowledged,
      probed: probed,
      dropped: dropped,
      blocked: blocked,
      sideSent: sideSent,
      keyFrame: keyFrame,
      cap: { _ in },
      finish: finish,
      frames: frames,
      notices: notices,
      displayChanges: displayChanges,
      restarts: AsyncStream { $0.finish() },
      keep: nil
    )
  }
}
