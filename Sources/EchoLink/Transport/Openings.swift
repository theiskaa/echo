import Synchronization

/// The channels Network is opening on one connection, its streams and its datagrams' alike: one begun comes back before
/// this Mac ends the connection, whatever becomes of its caller, and none begins once it is to end. A class, as its
/// `Mutex` can't be copied, and not an actor, as a connection is ended where nothing can wait.
///
/// Either stopped the process (all over loopback). Network makes a channel inside the call that opens it, so a call cut
/// short lets go of one Echo never had: 38 of 27,168 side streams cancelled as they opened, on macOS 27.0.1, where the
/// task that sets the channel up hadn't run yet, and 1 of 13,505 on 26.2, where the stream was no longer connected. One
/// begun on a connection this Mac has ended starts that connection anew: 12 of 4,462 links discarded as their sound's
/// channel opened, on 27.0.1.
final class Openings: Sendable {
  private struct State {
    var underWay = 0
    var isClosed = false
  }

  /// How long an opening has to come back once its caller is cancelled, before it is cancelled too: far past the time
  /// one takes on a connection that is up (2 ms, 95th percentile 42 ms, eight at once, macOS 26.2 and 27.0.1). One
  /// still waiting for its handshake then makes no channel.
  static let grace = Duration.seconds(1)

  /// Fires once ``close()`` was called and nothing is opening any more: the connection may end.
  let over = Ending()
  private let state = Mutex(State())
  private let pause: @Sendable (Duration) async throws -> Void

  /// The openings of a connection on which none began yet.
  ///
  /// - Parameter pause: The clock's sleep.
  init(pause: @escaping @Sendable (Duration) async throws -> Void) {
    self.pause = pause
  }

  /// Opens a channel, and returns only once that came back: a caller that can't wait asks through a deadline, which
  /// leaves it behind (``withDeadline(_:failure:pause:_:)``).
  ///
  /// - Parameter open: Opens it on the connection.
  /// - Returns: The channel.
  /// - Throws: What `open` throws, or ``LinkError/closed`` where the connection is ending or the caller was cancelled
  ///   already.
  func open<Channel: Sendable>(_ open: @escaping @Sendable () async throws -> Channel) async throws -> Channel {
    let begins = state.withLock { state in
      guard !state.isClosed, !Task.isCancelled else {
        return false
      }
      state.underWay += 1
      return true
    }
    guard begins else {
      throw LinkError.closed
    }
    defer { change { $0.underWay -= 1 } }
    // Unstructured: no cancellation reaches it before its time, and it is waited for here to its end.
    let opening = Task { try await open() }
    return try await withTaskCancellationHandler {
      try await opening.value
    } onCancel: {
      // Unstructured: a timer that ends by itself, and cancels nothing where the opening came back.
      Task { [pause] in
        try? await pause(Self.grace)
        opening.cancel()
      }
    }
  }

  /// Lets nothing more open, as the connection is to end.
  func close() {
    change { $0.isClosed = true }
  }

  private func change(_ change: (inout State) -> Void) {
    let isOver = state.withLock { state in
      change(&state)
      return state.isClosed && state.underWay == 0
    }
    if isOver {
      over.finish()
    }
  }
}
