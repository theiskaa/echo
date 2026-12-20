import EchoWire
import Synchronization

/// The side streams the other Mac opens, handed to the session once it takes them. One that arrives before that, or
/// after the session stopped taking them, is ended at once.
///
/// It also says when the other Mac may open one more. Below macOS 27 every stream it opens is kept for as long as Echo
/// runs, as `EndedConnections` says, and Network lets it open a new one only as this Mac says so (`LinkListener`);
/// where nothing is kept, Network grants one as each is let go, and nothing is granted here. A Mac that was never let
/// in has no session, so it is granted none: what it can leave behind stays within the streams a connection starts
/// with (`LinkParameters.streams`). What ended before the session took them is owed, and granted as it does. Once the
/// link's session is over, whether it took them or not, or this Mac keeps too much, nothing more is granted. Grants
/// are decided and made in turn under a lock of their own, which closing takes too, as raising Network's allowance is
/// a read and then a write: two at once could lose one, and the other Mac would be a stream short for good. Network is
/// asked outside the lock that hands streams to the session, so neither waits on the other.
///
/// A class, as its `Mutex` can't be copied, and not an actor, as ``take()`` answers a session that doesn't wait and a
/// stream's end is told from where nothing can.
package final class SideArrivals: Sendable {
  private enum Phase {
    case waiting(owed: Int)
    case taking(AsyncStream<SideStream<FileMessage>>.Continuation)
    case over
  }

  private let phase = Mutex(Phase.waiting(owed: 0))
  private let granting = Mutex(())
  private let kept: KeptParts
  private let grant: @Sendable (Int) -> Void

  /// Nothing taken yet, and nothing to grant, as on the viewer and where there is no QUIC.
  package convenience init() {
    self.init(keptBy: EndedConnections.kept, grant: { _ in })
  }

  /// Nothing taken yet.
  ///
  /// - Parameters:
  ///   - kept: What keeps the streams that arrive.
  ///   - grant: Lets the other Mac open this many more streams.
  init(keptBy kept: KeptParts, grant: @escaping @Sendable (Int) -> Void) {
    self.kept = kept
    self.grant = grant
  }

  /// Hands a stream the other Mac opened to the session, unless this Mac keeps too much.
  ///
  /// - Returns: Whether the session took it; when not, the caller ends it.
  package func offer(_ stream: SideStream<FileMessage>) -> Bool {
    guard !kept.filled.hasEnded else {
      return false
    }
    return phase.withLock { phase in
      guard case .taking(let taking) = phase, case .enqueued = taking.yield(stream) else {
        return false
      }
      return true
    }
  }

  /// A stream the other Mac opened is over: it may open one more, now while a session takes its streams, once one does
  /// when none has yet, and never once the session is over or this Mac keeps too much. Decided and granted in turn
  /// with every other grant and with ``close()``, so none is made once that returns.
  func ended() {
    granting.withLock { _ in
      let now = phase.withLock { phase in
        switch phase {
        case .waiting(let owed):
          phase = .waiting(owed: owed + 1)
          return false
        case .taking:
          return true
        case .over:
          return false
        }
      }
      if now, mayGrant {
        grant(1)
      }
    }
  }

  /// A stream the other Mac opened arrived: it is held from now, for good below macOS 27 and weighed as it is, then
  /// handed to the session, or read and ended at once when none takes it or this Mac keeps too much, and waited on
  /// until it is settled, when ``ended()`` is told; what the session left unread on it is read then. Generic over the
  /// stream, so the rules are tested without a connection.
  ///
  /// - Parameters:
  ///   - stream: The stream, past its lane byte.
  ///   - reading: Reads what it carried that no session will, dropping it.
  ///   - side: The side stream on its hold.
  func arrived<Stream: Sendable>(
    _ stream: Stream,
    reading: SideReading<Stream>,
    as side: (SideHold<Stream>) -> SideStream<FileMessage>
  ) async {
    let hold = SideHold.accepted(stream, keptBy: kept, grant: ended)
    let side = side(hold)
    guard offer(side) else {
      _ = await hold.lending(reading.unread)
      await side.end()
      await hold.released.wait()
      return
    }
    await hold.released.wait()
    await reading.leftover(stream)
  }

  /// The streams the other Mac opens from now on, until the session stops reading them. Only the first call gets them;
  /// a later one ends at once.
  ///
  /// - Returns: The streams.
  package func take() -> AsyncStream<SideStream<FileMessage>> {
    let (streams, taking) = AsyncStream<SideStream<FileMessage>>.makeStream()
    let owed = phase.withLock { phase -> Int? in
      guard case .waiting(let owed) = phase else {
        return nil
      }
      phase = .taking(taking)
      return owed
    }
    guard let owed else {
      taking.finish()
      return streams
    }
    if owed > 0 {
      granting.withLock { _ in
        if isTaking, mayGrant {
          grant(owed)
        }
      }
    }
    taking.onTermination = { [weak self] _ in
      self?.close()
    }
    return streams
  }

  /// No more are taken: the session is over. Once this returns no stream more is granted.
  package func close() {
    let taking = granting.withLock { _ in
      phase.withLock { phase -> AsyncStream<SideStream<FileMessage>>.Continuation? in
        defer { phase = .over }
        guard case .taking(let taking) = phase else {
          return nil
        }
        return taking
      }
    }
    taking?.finish()
  }

  // Where nothing is kept, Network grants a stream itself as each is let go, so one granted here too would be one more
  // the other Mac could hold open at once; and once this Mac keeps too much, none is, so a session running then can
  // leave no more than the streams it may open already.
  private var mayGrant: Bool {
    kept.forGood && !kept.filled.hasEnded
  }

  /// Whether a session took the streams: the Mac was let in.
  var taken: Bool {
    phase.withLock { phase in
      guard case .waiting = phase else {
        return true
      }
      return false
    }
  }

  private var isTaking: Bool {
    phase.withLock { phase in
      guard case .taking = phase else {
        return false
      }
      return true
    }
  }
}
