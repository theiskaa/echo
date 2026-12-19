import Foundation
import Network

/// Sends on a QUIC stream so that cancellation never reaches Network, which traps when a send is cancelled midway, as
/// one is while a session winds down. A cancelled caller returns at once; the send itself runs to its end alone, and is
/// counted once it has gone.
///
/// The task each send takes costs under a microsecond (0.93 µs measured on an M-series Mac, release build), against
/// at most a few hundred sends a second: frames, acknowledgements, input and clock probes together.
enum ShieldedSend {
  /// Sends `data` on `stream`.
  ///
  /// - Parameters:
  ///   - data: The bytes.
  ///   - stream: The stream.
  ///   - tally: Counts the bytes once they have gone.
  /// - Throws: ``LinkError/closed`` when the stream has ended or the caller was cancelled.
  static func send(
    _ data: Data,
    on stream: QUIC.Stream<QUICStream>,
    counting tally: LinkTally
  ) async throws(LinkError) {
    guard !Task.isCancelled else {
      throw .closed
    }
    let race = Race<Bool>()
    let sent = await withTaskCancellationHandler {
      await withCheckedContinuation { (waiting: CheckedContinuation<Bool, Never>) in
        race.wait(waiting)
        // Unstructured: the send runs to its end even when the caller stops waiting for it.
        Task {
          let sent = (try? await stream.send(data)) != nil
          if sent {
            tally.sent(data.count)
          }
          race.settle(sent)
        }
      }
    } onCancel: {
      race.settle(false)
    }
    guard sent else {
      throw .closed
    }
  }

  /// Runs a send the way ``send(_:on:counting:)`` does, for a caller that reaches its stream only while the send runs,
  /// as a side stream does, so the task that outlives a cancelled caller holds no stream of its own. The frame path
  /// keeps the variant above, which needs no closure of its own.
  ///
  /// - Parameter sending: Sends, counts what went, and says whether it was sent.
  /// - Throws: ``LinkError/closed`` when it wasn't sent or the caller was cancelled.
  static func send(_ sending: @escaping @Sendable () async -> Bool) async throws(LinkError) {
    guard !Task.isCancelled else {
      throw .closed
    }
    let race = Race<Bool>()
    let sent = await withTaskCancellationHandler {
      await withCheckedContinuation { (waiting: CheckedContinuation<Bool, Never>) in
        race.wait(waiting)
        // Unstructured: the send runs to its end even when the caller stops waiting for it.
        Task { race.settle(await sending()) }
      }
    } onCancel: {
      race.settle(false)
    }
    guard sent else {
      throw .closed
    }
  }
}
