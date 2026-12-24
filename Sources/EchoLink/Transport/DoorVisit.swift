import Synchronization

/// One connection at the shared Mac's door, from when the listener takes it until it ends.
///
/// Network hands a connection over before its handshake, when the other Mac's key can't be read yet; it can once a
/// stream has arrived, so the door decides as the first stream comes, of any lane or none: a paired key goes through,
/// never waiting or charged, and any other key goes to the ``Doorway``. Until then the connection proved nothing, not
/// even its address, so one whose handshake never finishes charges no address. One whose handshake finished and on
/// which no stream at all arrived charges its address, as it may not be paired: so does every look, whoever looks, and
/// a paired Mac's dial that lost its race before it opened one, or was gone before its key was read. That costs a
/// paired Mac nothing, as its key never waits for a place; a device not yet paired at its address has one fewer for up
/// to thirty-two seconds.
///
/// A class, as its `Mutex` can't be copied, and not an actor, as Network says the handshake finished from a handler
/// that can't wait, and a link says it was let in from where nothing waits.
final class DoorVisit: Sendable {
  private struct State {
    var handshook = false
    // A stream came and the first of them is deciding, or has.
    var asked = false
    // The key showed: paired, or the door gave a ticket.
    var shown = false
    var ticket: Int?
    var over = false
    var arrived = 0
  }

  /// Fires when the door turns the connection away.
  let turnedAway = Ending()
  private let doorway: Doorway
  private let address: DoorAddress?
  private let paired: @Sendable (KeyHash) async -> Bool
  private let decided = Ending()
  private let state = Mutex(State())

  /// A connection just taken.
  ///
  /// - Parameters:
  ///   - doorway: The door for keys that aren't paired.
  ///   - address: Where it came from, if Network said.
  ///   - paired: Whether a key is paired here.
  init(at doorway: Doorway, from address: DoorAddress?, paired: @escaping @Sendable (KeyHash) async -> Bool) {
    self.doorway = doorway
    self.address = address
    self.paired = paired
  }

  /// Network said the handshake finished: where the connection came from is proven.
  func handshook() {
    state.withLock { $0.handshook = true }
  }

  /// A stream arrived, of any lane, with the key the handshake showed. The first decides, as a paired key goes through
  /// and any other goes to the door; the others wait for that.
  ///
  /// - Parameter key: The other Mac's key; nil when it can't be read, as for a key that isn't paired.
  /// - Returns: Whether the connection goes on: false once it was turned away or ended.
  func through(_ key: KeyHash?) async -> Bool {
    let first = state.withLock { state in
      defer { state.asked = true }
      return !state.asked
    }
    if first {
      defer { decided.finish() }
      let isPaired = if let key { await paired(key) } else { false }
      // Under the lock, so a connection that ended meanwhile never comes to wait.
      state.withLock { state in
        guard !state.over else {
          return
        }
        state.shown = true
        if !isPaired {
          state.ticket = doorway.enter(from: address) { [turnedAway] in turnedAway.finish() }
        }
      }
    } else {
      await decided.wait()
    }
    return state.withLock { $0.shown && !$0.over } && !turnedAway.hasEnded
  }

  /// The connection was let in, or its request reached the person.
  func letIn() {
    if let ticket = state.withLock({ $0.ticket }) {
      doorway.letIn(ticket)
    }
  }

  /// A stream arrived while no session takes the connection's streams. Until one does, the connection may open no
  /// more in all than a connection starts with (`LinkParameters.streams`), however many of them it ends: where streams
  /// are let go, Network grants a new one as each goes, so only this bounds what a Mac never let in can open.
  ///
  /// - Returns: Whether the connection may go on.
  func arrived() -> Bool {
    state.withLock { state in
      state.arrived += 1
      return state.arrived <= LinkParameters.streams
    }
  }

  /// The connection ended. One still waiting at the door takes a place; one whose handshake finished and on which no
  /// stream arrived does too. Calling it again does nothing.
  func left() {
    let (ticket, streamless) = state.withLock { state in
      defer { state.over = true }
      return state.over ? (nil, false) : (state.ticket, state.handshook && !state.asked)
    }
    if let ticket {
      doorway.leave(ticket)
    } else if streamless {
      doorway.leftWithoutStream(from: address)
    }
  }
}
