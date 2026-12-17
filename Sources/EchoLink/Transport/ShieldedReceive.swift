/// How one Mac receives on the streams of a QUIC connection: as Network does, or, on the shared Mac where it keeps
/// every stream for good (`EndedConnections`), so that no cancellation reaches Network.
///
/// A cancelled receive cancels its stream, and on macOS 26.2 that cancel reads the connection's QUIC state to let the
/// other Mac open a stream more, which stops the process once Network is failing the connection or has torn it down.
/// A connection ending is what cancels the tasks reading its streams, so that was the very moment the shared Mac
/// stopped: a viewer's standby dials, each hung up as its lanes arrived over a network that lost seconds at a time,
/// brought one down as its listener cancelled their reads (2026-12-17).
///
/// Shielded, a receive runs in a task of its own that no cancellation reaches, and a cancelled caller returns at once;
/// the receive ends by itself as its bytes come, its stream ends, or Network fails it with its connection. One given up
/// on while its connection stays up is still cut, so a stream that goes on sending is read no longer, as before: only
/// once ``settling`` has passed without the connection ending, so a connection Network is ending is never cut into.
/// The task each receive takes costs under a microsecond, as `ShieldedSend`'s does.
struct ShieldedReceive: Sendable {
  private struct Shield: Sendable {
    let ending: Ending
    let pause: @Sendable (Duration) async throws -> Void

    // Cuts a receive its caller gave up on, once its connection stayed up for ``settling``: one Network is ending is
    // left to fail by itself.
    func cut(_ running: Task<Void, Never>) {
      // Unstructured: the cut waits on the connection for a moment, and nothing waits on the cut.
      Task {
        await withTaskGroup(of: Void.self) { group in
          group.addTask {
            await ending.wait()
          }
          group.addTask {
            try? await pause(ShieldedReceive.settling)
          }
          await group.next()
          group.cancelAll()
        }
        guard !ending.hasEnded else {
          return
        }
        running.cancel()
      }
    }
  }

  /// Receives as Network does, cancellation and all, as the viewer does on the streams it opens and a shared Mac that
  /// keeps nothing does.
  static let plain = ShieldedReceive(shield: nil)

  /// How long a receive given up on waits for its connection to end before it is cut. Network reports a connection it
  /// ends within a millisecond or so of failing its receives (macOS 27, loopback), and a hundred times that is still
  /// nothing a person sees.
  static let settling = Duration.milliseconds(100)

  private let shield: Shield?

  private init(shield: Shield?) {
    self.shield = shield
  }

  /// Shields the receives on one connection's streams.
  ///
  /// - Parameters:
  ///   - ending: Fires once the connection ends.
  ///   - pause: The clock's sleep, which times the wait before a cut.
  init(ending: Ending, pause: @escaping @Sendable (Duration) async throws -> Void) {
    self.init(shield: Shield(ending: ending, pause: pause))
  }

  /// Runs one receive.
  ///
  /// - Parameter receiving: The receive.
  /// - Returns: What it handed back.
  /// - Throws: ``LinkError/closed`` when it failed or the caller was cancelled.
  func receive<Value: Sendable>(
    _ receiving: @escaping @Sendable () async throws -> Value
  ) async throws(LinkError) -> Value {
    guard let shield else {
      do {
        return try await receiving()
      } catch {
        throw .closed
      }
    }
    guard !Task.isCancelled else {
      throw .closed
    }
    let race = Race<Result<Value, LinkError>>()
    // Unstructured: no cancellation of the caller reaches the receive, which runs to its own end, or is cut once given
    // up on while its connection stays up.
    let running = Task {
      do {
        race.settle(.success(try await receiving()))
      } catch {
        race.settle(.failure(.closed))
      }
    }
    let result = await withTaskCancellationHandler {
      await withCheckedContinuation { (waiting: CheckedContinuation<Result<Value, LinkError>, Never>) in
        race.wait(waiting)
      }
    } onCancel: {
      if race.settle(.failure(.closed)) {
        shield.cut(running)
      }
    }
    return try result.get()
  }
}
