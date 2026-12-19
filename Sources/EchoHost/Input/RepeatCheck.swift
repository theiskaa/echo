import Carbon.HIToolbox
import EchoWire

/// When this Mac's key repeat settings are read again for the viewer: at the first key that goes down after every key
/// the viewer sent was up, as a person changes them in System Settings between presses, never while a key is held.
/// Caps Lock is not held: the viewer sends it down while it is on, however long ago it was pressed. While the screen is
/// locked nothing is posted, so nothing counts as held, and a lock lets go of everything: both are told with each
/// message, as the poster knows them at once. Pure.
struct RepeatCheck: Equatable {
  private static let capsLock = UInt16(kVK_CapsLock)

  private var down: Set<UInt16> = []
  // How many times the screen had locked when the last message came.
  private var locks = 0

  /// Notes one message posted from the viewer.
  ///
  /// - Parameters:
  ///   - message: The message.
  ///   - locked: Whether the screen is locked now.
  ///   - locks: How many times the screen has locked so far.
  /// - Returns: Whether the settings are read again now.
  mutating func posted(_ message: InputMessage, locked: Bool = false, locks: Int = 0) -> Bool {
    if locks != self.locks {
      self.locks = locks
      down = []
    }
    switch message.postedAs {
    case _ where locked:
      break
    case .key(let key) where key.code == Self.capsLock:
      break
    case .key(let key) where key.down:
      let first = down.isEmpty
      down.insert(key.code)
      return first
    case .key(let key):
      down.remove(key.code)
    case .letGo:
      down = []
    default:
      break
    }
    return false
  }
}
