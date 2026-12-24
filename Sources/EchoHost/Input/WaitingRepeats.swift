import EchoWire

/// The input waiting in the poster's queue, behind something slow there, as a drop of files. The end of the session or
/// the screen locking cuts everything queued before it, keys, text, clicks, a clipboard and a system action alike, and
/// so does a let go for what something slow held up, so nothing sent before a release lands long after it. What only
/// came bunched up with a let go, as typing a stall held back does with the one the stall brought, goes in its turn,
/// ahead of the release. A held key's repeat is also dropped once a newer repeat of its key, its up or a let go is
/// queued after it, so what waited is never posted as a burst. A repeat is a key going down while it is down already,
/// as queued. While the screen is locked, when nothing is posted, no key is counted as down. Pure.
struct WaitingRepeats: Equatable {
  /// A message's place in the queue, checked at its turn.
  struct Ticket: Equatable {
    /// Its number, in the order queued.
    let number: Int
    /// Whether it is a held key's repeat; never for anything but a key.
    let isRepeat: Bool
  }

  // The keys down as queued, so far.
  private var down: Set<UInt16> = []
  // How many messages, other things and cuts have been queued, which numbers each ticket.
  private var queued = 0
  // For each key, the number of the newest message queued that makes the repeats before it stale.
  private var newest: [UInt16: Int] = [:]
  // The number of the newest let go or cut, which ends what goes on or is held since before it.
  private var letGo = 0
  // The number of the newest cut, or let go that something slow held up what was before it to, which makes everything
  // queued before it stale.
  private var cutOff = 0
  /// Whether the screen is locked, as queued.
  private(set) var locked = false
  /// How many times the screen has locked, as queued.
  private(set) var locks = 0

  /// Notes a message as it is queued.
  ///
  /// - Parameter message: The message.
  /// - Returns: The message's ticket, for ``isStale(_:of:)`` at its turn; nil for a let go, which is the release
  ///   itself, and for a key while locked, which counts as nothing.
  mutating func queue(_ message: InputMessage) -> Ticket? {
    switch message {
    case .key where locked, .paste where locked:
      return nil
    // A paste is a press of its own, never a repeat, whatever of its key is held.
    case .paste(let paste):
      queued += 1
      down.insert(paste.key.code)
      return Ticket(number: queued, isRepeat: false)
    case .key(let key):
      queued += 1
      let isRepeat = key.down && !down.insert(key.code).inserted
      if !key.down {
        down.remove(key.code)
      }
      if isRepeat || !key.down {
        newest[key.code] = queued
      }
      return Ticket(number: queued, isRepeat: isRepeat)
    case .letGo:
      letKeysGo()
      return nil
    default:
      queued += 1
      return Ticket(number: queued, isRepeat: false)
    }
  }

  /// Notes something other than a message as it is queued, as a drop of files, which a let go, the end of the session
  /// or a lock queued after it ends, waiting or under way.
  ///
  /// - Returns: Its ticket, for ``isOver(_:)`` at its turn and as it goes on.
  mutating func queueOther() -> Ticket {
    queued += 1
    return Ticket(number: queued, isRepeat: false)
  }

  /// The screen locked or unlocked, as queued: locking lets go of everything queued before it.
  ///
  /// - Parameter locked: Whether it is locked.
  mutating func lock(_ locked: Bool) {
    if locked {
      cut()
      locks += 1
    }
    self.locked = locked
  }

  /// Everything queued so far is cut, as at a lock or the session's end: nothing waiting goes, and no key counts as
  /// down.
  mutating func cut() {
    letKeysGo()
    cutOff = letGo
  }

  /// Something slow had its turn: what waited behind it since before a let go is stale now.
  mutating func heldUp() {
    cutOff = letGo
  }

  // No key queued so far counts as down.
  private mutating func letKeysGo() {
    queued += 1
    letGo = queued
    down = []
    newest = [:]
  }

  /// Whether a let go or a cut was queued since: what goes on for a while, as a drop, or is held, as a press, ends
  /// with it.
  ///
  /// - Parameter ticket: Its ticket, as ``queue(_:)`` or ``queueOther()`` gave it.
  /// - Returns: Whether one was.
  func isOver(_ ticket: Ticket) -> Bool {
    ticket.number <= letGo
  }

  /// Whether a message whose turn came is dropped, as something queued after it made it stale.
  ///
  /// - Parameters:
  ///   - ticket: Its ticket, as ``queue(_:)`` gave it.
  ///   - code: Its key; nil for anything but a key.
  /// - Returns: Whether it is dropped.
  func isStale(_ ticket: Ticket, of code: UInt16? = nil) -> Bool {
    ticket.number <= cutOff || ticket.isRepeat && (isOver(ticket) || newest[code ?? 0, default: 0] > ticket.number)
  }
}
