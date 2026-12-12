import Synchronization

/// The shared Mac's door: who is in but not yet let in, and how many more the listener may take.
///
/// A connection waits from when it is taken until it is let in: a paired Mac before its welcome, a new one before its
/// request reaches the person. Past `room` of them, the one that has waited longest is turned away, so a crowd can't
/// hold the shared Mac and can't keep a real Mac out either: it would have to arrive faster than one gets in. One
/// that is turned away, or ends still waiting, was never let in: what it leaves is kept for good, so a crowd of those
/// is taken only at ``DoorPace``'s pace.
///
/// A class, as its `Mutex` can't be copied, and not an actor, as a link says it was let in from where nothing waits
/// (`Link.cleared`).
final class Doorway: Sendable {
  private struct Waiting {
    let ticket: Int
    let turnAway: @Sendable () -> Void
  }

  private struct State {
    var next = 0
    var waiting: [Waiting] = []
    var pace: DoorPace
  }

  /// How many connections may wait at once: a viewer, its reconnect and a few Macs' panels asking at once fit with
  /// room to spare.
  static let room = 8

  private let room: Int
  private let now: @Sendable () -> Duration
  private let admit: @Sendable (Int) -> Void
  private let state: Mutex<State>
  // How long until the door, with no place free, has one again by itself.
  private let shuts: AsyncStream<Duration>
  private let shut: AsyncStream<Duration>.Continuation

  /// A door nobody waits at.
  ///
  /// - Parameters:
  ///   - room: How many may wait at once.
  ///   - pace: How fast it takes Macs it never lets in.
  ///   - now: The time, on the clock the pace is counted on.
  ///   - admit: Tells the listener how many connections it may take from now.
  init(
    room: Int = Doorway.room,
    pace: DoorPace = DoorPace(),
    now: @escaping @Sendable () -> Duration,
    admit: @escaping @Sendable (Int) -> Void
  ) {
    self.room = room
    self.now = now
    self.admit = admit
    state = Mutex(State(pace: pace))
    (shuts, shut) = AsyncStream.makeStream(bufferingPolicy: .bufferingNewest(1))
  }

  /// Counts a new connection; when that makes too many, the one waiting longest is turned away.
  ///
  /// - Parameter turnAway: Ends this connection, if it is ever the one turned away.
  /// - Returns: Its ticket, for ``letIn(_:)`` and ``leave(_:)``.
  func enter(turnAway: @escaping @Sendable () -> Void) -> Int {
    let (ticket, turned) = state.withLock { state in
      let ticket = state.next
      state.next += 1
      state.waiting.append(Waiting(ticket: ticket, turnAway: turnAway))
      var turned: (@Sendable () -> Void)?
      if state.waiting.count > room {
        turned = state.waiting.removeFirst().turnAway
        state.pace.left(at: now())
      }
      count(state.pace)
      return (ticket, turned)
    }
    turned?()
    return ticket
  }

  /// The connection was let in, or its request reached the person: it no longer waits, and costs the door nothing.
  /// Calling it again, or after ``leave(_:)``, does nothing.
  ///
  /// - Parameter ticket: Its ticket.
  func letIn(_ ticket: Int) {
    state.withLock { state in
      _ = Self.stopsWaiting(ticket, in: &state)
    }
  }

  /// The connection ended. One that was still waiting, so never let in, takes one of the door's places for a while.
  /// Calling it again, or after the connection was let in or turned away, does nothing.
  ///
  /// - Parameter ticket: Its ticket.
  func leave(_ ticket: Int) {
    state.withLock { state in
      guard Self.stopsWaiting(ticket, in: &state) else {
        return
      }
      state.pace.left(at: now())
      count(state.pace)
    }
  }

  /// Opens the door again as places come back, until cancelled: with none free the listener takes no connection, so
  /// nothing else would count them. It waits only while the door is shut.
  ///
  /// - Parameter pause: The clock's sleep.
  func reopening(pause: @escaping @Sendable (Duration) async throws -> Void) async {
    for await wait in shuts {
      guard (try? await pause(wait)) != nil else {
        return
      }
      state.withLock { count($0.pace) }
    }
  }

  private static func stopsWaiting(_ ticket: Int, in state: inout State) -> Bool {
    guard let index = state.waiting.firstIndex(where: { $0.ticket == ticket }) else {
      return false
    }
    state.waiting.remove(at: index)
    return true
  }

  // Tells the listener the places free now, under the lock, so two counts never reach it out of order.
  private func count(_ pace: DoorPace) {
    let now = now()
    let free = pace.free(at: now)
    admit(free)
    if free == 0, let wait = pace.wait(at: now) {
      shut.yield(wait)
    }
  }
}
