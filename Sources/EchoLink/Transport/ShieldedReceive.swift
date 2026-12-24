import Synchronization

/// How one Mac receives on the streams of a QUIC connection: as Network does, or, where it keeps every stream for good
/// (`EndedConnections`), so that no cancellation ever reaches Network.
///
/// A cancelled receive cancels its stream, and on macOS 26.2 that cancel reads the stream's number, and on the shared
/// Mac the connection's QUIC state too, to let the other Mac open a stream more. Either stops the process once Network
/// is failing the connection or has torn it down. A connection ending is what cancels the tasks reading its streams, so
/// that was the very moment the shared Mac stopped: a viewer's standby dials, each hung up as its lanes arrived over a
/// network that lost seconds at a time, brought one down as its listener cancelled their reads (2026-12-17). Nothing
/// tells this Mac a connection is being torn down before Network has begun, so no cancel is safe at any moment, however
/// long it waits.
///
/// Shielded, a receive runs in a task of its own that no cancellation reaches, and a cancelled caller returns at once.
/// The receive it gave up on then owns the stream: it goes on reading it, dropping what comes, until the stream ends or
/// Network fails it with its connection, so nothing the other Mac sends piles up unread in a stream kept for good, and
/// no other reader takes the stream from then on. While it reads it weighs ``EndedConnections/draining`` in what this
/// Mac keeps, so a crowd of streams that never end stops sharing as kept ones do. The task each receive takes costs
/// under a microsecond, as `ShieldedSend`'s does, and a viewer's frame comes as soon as without it: 1.2 ms from the
/// shared Mac's send to its hands, 95th percentile 2.9 ms, either way (sixty a second over loopback, macOS 26.2, 2,400
/// each). Generic over the stream, so the rules are tested without a connection.
struct ShieldedReceive<Stream: AnyObject & Sendable>: Sendable {
  // The streams whose readers gave up, each read to its end by the receive left on it, with the weight it carries
  // meanwhile. Keyed by identity, which no other stream takes while it is kept for good, as every one here is.
  private final class Drains: Sendable {
    private enum Drain {
      case draining(release: @Sendable () -> Void)
      case drained
    }

    let drop: @Sendable (Stream) async throws -> Bool
    private let kept: KeptParts
    private let state = Mutex<[ObjectIdentifier: Drain]>([:])

    init(kept: KeptParts, drop: @escaping @Sendable (Stream) async throws -> Bool) {
      self.kept = kept
      self.drop = drop
    }

    // Whether a reader gave up on the stream, which is read by the receive it left from then on.
    func isTaken(_ stream: ObjectIdentifier) -> Bool {
      state.withLock { $0[stream] != nil }
    }

    // The caller gives up, if `settle` says its receive hadn't answered yet: the stream is the receive's from now on,
    // and weighed. Under the lock, so ``drained(_:)`` always finds what this left.
    func givingUp(_ stream: ObjectIdentifier, unless settle: () -> Bool) {
      state.withLock { drains in
        guard settle() else {
          return
        }
        drains[stream] = .draining(release: kept.weigh(EndedConnections.draining))
      }
    }

    // The stream ended, or failed: it weighs nothing more.
    func drained(_ stream: ObjectIdentifier) {
      let release = state.withLock { drains -> (@Sendable () -> Void)? in
        guard case .draining(let release) = drains[stream] else {
          return nil
        }
        drains[stream] = .drained
        return release
      }
      release?()
    }
  }

  private let drains: Drains?

  /// Receives as Network does, cancellation and all, as a Mac that keeps nothing does.
  static var plain: Self {
    Self(drains: nil)
  }

  private init(drains: Drains?) {
    self.drains = drains
  }

  /// Shields the receives on one connection's streams.
  ///
  /// - Parameters:
  ///   - kept: What this Mac keeps, which a stream read to its end after its reader gave up weighs in meanwhile.
  ///   - drop: Reads what came on a stream and drops it, saying whether the stream ended.
  init(kept: KeptParts, drop: @escaping @Sendable (Stream) async throws -> Bool) {
    self.init(drains: Drains(kept: kept, drop: drop))
  }

  /// Runs one receive on `stream`.
  ///
  /// - Parameters:
  ///   - stream: The stream.
  ///   - receiving: The receive.
  /// - Returns: What it handed back.
  /// - Throws: ``LinkError/closed`` when it failed, the caller was cancelled, or a reader gave up on the stream before.
  func receive<Value: Sendable>(
    on stream: Stream,
    _ receiving: @escaping @Sendable (Stream) async throws -> Value
  ) async throws(LinkError) -> Value {
    // A receive begun by a task already cancelled cancels its stream, and Network then sets the stream up anew, in a
    // task that stops the process when the stream goes before it has run (4 of 1,256 connections, macOS 27.0.1).
    guard !Task.isCancelled else {
      throw .closed
    }
    guard let drains else {
      do {
        return try await receiving(stream)
      } catch {
        throw .closed
      }
    }
    let id = ObjectIdentifier(stream)
    guard !drains.isTaken(id) else {
      throw .closed
    }
    let race = Race<Result<Value, LinkError>>()
    // Unstructured: no cancellation of the caller reaches the receive, which runs to its own end, and once its caller
    // gave up reads the stream to its end.
    Task {
      let result: Result<Value, LinkError>
      do {
        result = .success(try await receiving(stream))
      } catch {
        result = .failure(.closed)
      }
      guard !race.settle(result) else {
        return
      }
      if case .success = result {
        while (try? await drains.drop(stream)) == false {}
      }
      drains.drained(id)
    }
    let result = await withTaskCancellationHandler {
      await withCheckedContinuation { (waiting: CheckedContinuation<Result<Value, LinkError>, Never>) in
        race.wait(waiting)
      }
    } onCancel: {
      drains.givingUp(id) {
        race.settle(.failure(.closed))
      }
    }
    return try result.get()
  }
}
