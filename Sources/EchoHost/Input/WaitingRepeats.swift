import EchoWire

/// The input waiting in the poster's queue, behind something slow there, as a drop of files. A let go, the end of the
/// session or the screen locking cuts everything queued before it, keys, text, clicks, a clipboard and a system action
/// alike, so nothing sent before a release lands after it. A held key's repeat is also dropped once a newer repeat of
/// its key or its up is queued after it, so what waited is never posted as a burst. A repeat is a key going down while
/// it is down already, as queued. While the screen is locked, when nothing is posted, no key is counted as down. Pure.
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
  // The number of the newest cut, which makes every key queued before it stale.
  private var letGo = 0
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
      cut()
      return nil
    default:
      queued += 1
      return Ticket(number: queued, isRepeat: false)
    }
  }

  /// Notes something other than a message as it is queued, as a drop of files, which a let go, the end of the session
  /// or a lock queued after it cuts as it cuts a message.
  ///
  /// - Returns: Its ticket, for ``isStale(_:of:)`` at its turn and as it goes on.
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

  /// Everything queued so far is cut, as at a let go, a lock or the session's end: nothing waiting goes, and no key
  /// counts as down.
  mutating func cut() {
    queued += 1
    letGo = queued
    down = []
    newest = [:]
  }

  /// Whether a message whose turn came is dropped, as something queued after it made it stale.
  ///
  /// - Parameters:
  ///   - ticket: Its ticket, as ``queue(_:)`` gave it.
  ///   - code: Its key; nil for anything but a key.
  /// - Returns: Whether it is dropped.
  func isStale(_ ticket: Ticket, of code: UInt16? = nil) -> Bool {
    ticket.number <= letGo || ticket.isRepeat && newest[code ?? 0, default: 0] > ticket.number
  }
}
