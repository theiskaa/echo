import EchoWire

/// The repeats of a held key waiting in the poster's queue, behind something slow there, as a drop of files: a repeat
/// still waiting as a newer repeat of its key, the key's up, a let go, the end of the session or the screen locking is
/// queued after it is dropped once its turn comes, so what waited is never posted as a burst, nor after a release. A
/// repeat is a key going down while it is down already, as queued; a first down, an up and everything else always go.
/// While the screen is locked, when nothing is posted, no key is counted as down. Pure.
struct WaitingRepeats: Equatable {
  // The keys down as queued, so far.
  private var down: Set<UInt16> = []
  // How many key messages and let goes have been queued, which numbers each repeat.
  private var queued = 0
  // For each key, the number of the newest message queued that makes the repeats before it stale.
  private var newest: [UInt16: Int] = [:]
  // The number of the newest let go queued, which makes every repeat before it stale.
  private var letGo = 0
  // Whether the screen is locked, as queued.
  private var locked = false

  /// Notes a message as it is queued.
  ///
  /// - Parameter message: The message.
  /// - Returns: The repeat's number, for ``isStale(_:of:)`` at its turn; nil for anything but a repeat.
  mutating func queue(_ message: InputMessage) -> Int? {
    switch message {
    case .key where locked:
      return nil
    case .key(let key):
      queued += 1
      if key.down {
        guard !down.insert(key.code).inserted else {
          return nil
        }
      } else {
        down.remove(key.code)
      }
      newest[key.code] = queued
      return key.down ? queued : nil
    case .letGo:
      cut()
      return nil
    default:
      return nil
    }
  }

  /// The screen locked or unlocked, as queued: locking lets go of everything queued before it.
  ///
  /// - Parameter locked: Whether it is locked.
  mutating func lock(_ locked: Bool) {
    if locked {
      cut()
    }
    self.locked = locked
  }

  /// Everything queued so far is let go, as the session ends: no repeat waiting goes.
  mutating func cut() {
    queued += 1
    letGo = queued
    down = []
    newest = [:]
  }

  /// Whether a repeat whose turn came is dropped, as something queued after it made it stale.
  ///
  /// - Parameters:
  ///   - number: Its number, as ``queue(_:)`` gave it.
  ///   - code: Its key.
  /// - Returns: Whether it is dropped.
  func isStale(_ number: Int, of code: UInt16) -> Bool {
    number <= letGo || newest[code, default: 0] > number
  }
}
