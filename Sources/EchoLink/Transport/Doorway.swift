import Network
import Synchronization

/// The shared Mac's door: who is in but not yet let in, and from which addresses it takes no more for now.
///
/// A connection waits from when it is taken until it is let in: a paired Mac before its welcome, a new one before its
/// request reaches the person. Past `room` of them, the one that has waited longest is turned away, so a crowd can't
/// hold the shared Mac and can't keep a real Mac out either: it would have to arrive faster than one gets in. One
/// that is turned away, or ends still waiting, was never let in: what it leaves is kept for good, so each address's
/// connections of that kind are taken only at ``DoorPace``'s pace, and one from an address with no place left is
/// turned away as it comes.
///
/// A class, as its `Mutex` can't be copied, and not an actor, as a link says it was let in from where nothing waits
/// (`Link.cleared`).
final class Doorway: Sendable {
  private struct Waiting {
    let ticket: Int
    let address: NWEndpoint.Host?
    let turnAway: @Sendable () -> Void
  }

  private struct State {
    var next = 0
    var waiting: [Waiting] = []
    var pace: DoorPace<NWEndpoint.Host>
  }

  /// How many connections may wait at once: a viewer, its reconnect and a few Macs' panels asking at once fit with
  /// room to spare.
  static let room = 8

  private let room: Int
  private let now: @Sendable () -> Duration
  private let state: Mutex<State>

  /// A door nobody waits at.
  ///
  /// - Parameters:
  ///   - room: How many may wait at once.
  ///   - pace: How fast it takes, from each address, connections it never lets in.
  ///   - now: The time, on the clock the pace is counted on.
  init(
    room: Int = Doorway.room,
    pace: DoorPace<NWEndpoint.Host> = DoorPace(),
    now: @escaping @Sendable () -> Duration
  ) {
    self.room = room
    self.now = now
    state = Mutex(State(pace: pace))
  }

  /// Counts a new connection. One from an address with no place left is turned away at once and never waits; when one
  /// more waiting makes too many, the one waiting longest is turned away.
  ///
  /// - Parameters:
  ///   - address: Where it came from; one whose address can't be read is never paced.
  ///   - turnAway: Ends this connection, if it is ever the one turned away.
  /// - Returns: Its ticket, for ``letIn(_:)`` and ``leave(_:)``.
  func enter(from address: NWEndpoint.Host?, turnAway: @escaping @Sendable () -> Void) -> Int {
    let (ticket, turned) = state.withLock { state -> (Int, (@Sendable () -> Void)?) in
      let ticket = state.next
      state.next += 1
      let time = now()
      if let address, state.pace.free(for: address, at: time) == 0 {
        return (ticket, turnAway)
      }
      state.waiting.append(Waiting(ticket: ticket, address: address, turnAway: turnAway))
      guard state.waiting.count > room else {
        return (ticket, nil)
      }
      let oldest = state.waiting.removeFirst()
      Self.left(oldest, in: &state, at: time)
      return (ticket, oldest.turnAway)
    }
    turned?()
    return ticket
  }

  /// The connection was let in, or its request reached the person: it no longer waits, and costs its address nothing.
  /// Calling it again, or after ``leave(_:)``, does nothing.
  ///
  /// - Parameter ticket: Its ticket.
  func letIn(_ ticket: Int) {
    state.withLock { state in
      _ = Self.stopsWaiting(ticket, in: &state)
    }
  }

  /// The connection ended. One that was still waiting, so never let in, takes one of its address's places for a while.
  /// Calling it again, or after the connection was let in or turned away, does nothing.
  ///
  /// - Parameter ticket: Its ticket.
  func leave(_ ticket: Int) {
    state.withLock { state in
      guard let waiting = Self.stopsWaiting(ticket, in: &state) else {
        return
      }
      Self.left(waiting, in: &state, at: now())
    }
  }

  private static func stopsWaiting(_ ticket: Int, in state: inout State) -> Waiting? {
    guard let index = state.waiting.firstIndex(where: { $0.ticket == ticket }) else {
      return nil
    }
    return state.waiting.remove(at: index)
  }

  // A connection that waited leaves without being let in: its address, when known, gives up a place.
  private static func left(_ waiting: Waiting, in state: inout State, at now: Duration) {
    if let address = waiting.address {
      state.pace.left(address, at: now)
    }
  }
}
