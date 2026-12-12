import Synchronization

/// The shared Mac's door, for connections whose first stream showed a key that isn't paired: which of them wait to be
/// let in, and from which addresses it takes no more for now. A paired key never comes here (`DoorVisit`).
///
/// A connection waits from when its key showed until it is let in, as a new Mac before its request reaches the person.
/// Past `room` of them, the oldest from the address with the most waiting is turned away, so a crowd turns its own away
/// first, and reaches one waiting from elsewhere only with one each from as many proven addresses as the room holds;
/// then the oldest waiting goes, as a Mac that answers is let in within moments of its request. One that is turned
/// away, or ends still waiting, was never let in: what it leaves is kept for good, so each address takes such
/// connections only at ``DoorPace``'s pace, and one from an address with no place left is turned away as its key shows.
///
/// A class, as its `Mutex` can't be copied, and not an actor, as a link says it was let in from where nothing waits
/// (`Link.cleared`).
final class Doorway: Sendable {
  private struct Waiting {
    let ticket: Int
    let address: DoorAddress?
    let turnAway: @Sendable () -> Void
  }

  private struct State {
    var next = 0
    var waiting: [Waiting] = []
    var pace: DoorPace<DoorAddress>
    var unnamed = false
  }

  /// How many connections may wait at once: a new Mac's request and a few panels asking at once fit with room to spare.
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
  init(room: Int = Doorway.room, pace: DoorPace<DoorAddress> = DoorPace(), now: @escaping @Sendable () -> Duration) {
    self.room = room
    self.now = now
    state = Mutex(State(pace: pace))
  }

  /// A connection's first stream showed a key that isn't paired. One from an address with no place left is turned away
  /// at once; otherwise it waits, and when that makes too many, the oldest from the address
  /// with the most waiting is turned away.
  ///
  /// - Parameters:
  ///   - address: Where it came from; those whose address can't be read are never paced, and count as one address in
  ///     the room.
  ///   - turnAway: Ends this connection, if it is ever the one turned away.
  /// - Returns: Its ticket, for ``letIn(_:)`` and ``leave(_:)``.
  func enter(from address: DoorAddress?, turnAway: @escaping @Sendable () -> Void) -> Int {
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
      let crowded = state.waiting.remove(at: Self.crowded(state.waiting))
      Self.left(crowded, in: &state, at: time)
      return (ticket, crowded.turnAway)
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

  /// A connection whose handshake finished, so proved where it came from, ended before any stream showed its key: it
  /// takes one of its address's places, as it may not be paired.
  ///
  /// - Parameter address: Where it came from.
  func leftUnshown(from address: DoorAddress?) {
    guard let address else {
      return
    }
    state.withLock { $0.pace.left(address, at: now()) }
  }

  /// The places free now for an address.
  ///
  /// - Parameter address: The address.
  /// - Returns: How many more of its connections may leave without being let in.
  func places(for address: DoorAddress) -> Int {
    state.withLock { $0.pace.free(for: address, at: now()) }
  }

  /// Notes a connection whose address can't be read.
  ///
  /// - Returns: Whether it is the first, so it is said once.
  func unnamed() -> Bool {
    state.withLock { state in
      defer { state.unnamed = true }
      return !state.unnamed
    }
  }

  private static func stopsWaiting(_ ticket: Int, in state: inout State) -> Waiting? {
    guard let index = state.waiting.firstIndex(where: { $0.ticket == ticket }) else {
      return nil
    }
    return state.waiting.remove(at: index)
  }

  // The oldest waiting from the address with the most waiting: the first, in arrival order, whose address has as many
  // as any.
  private static func crowded(_ waiting: [Waiting]) -> Int {
    var counts: [DoorAddress?: Int] = [:]
    for one in waiting {
      counts[one.address, default: 0] += 1
    }
    let most = counts.values.max() ?? 0
    return waiting.firstIndex { counts[$0.address] == most } ?? 0
  }

  // A connection that waited leaves without being let in: its address, when known, gives up a place.
  private static func left(_ waiting: Waiting, in state: inout State, at now: Duration) {
    if let address = waiting.address {
      state.pace.left(address, at: now)
    }
  }
}
