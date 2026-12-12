import Carbon.HIToolbox
import EchoWire

/// When this Mac's key repeat settings are read again for the viewer: at the first key that goes down after every key
/// the viewer sent was up, as a person changes them in System Settings between presses, never while a key is held.
/// Caps Lock is not held: the viewer sends it down while it is on, however long ago it was pressed. While the screen is
/// locked nothing is posted, so nothing counts as held. Pure.
struct RepeatCheck: Equatable {
  private static let capsLock = UInt16(kVK_CapsLock)

  private var down: Set<UInt16> = []
  private var locked = false

  /// Notes one message posted from the viewer.
  ///
  /// - Parameter message: The message.
  /// - Returns: Whether the settings are read again now.
  mutating func posted(_ message: InputMessage) -> Bool {
    switch message {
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

  /// The screen locked, which lets go of every key, or unlocked.
  ///
  /// - Parameter locked: Whether it is locked.
  mutating func lock(_ locked: Bool) {
    if locked {
      down = []
    }
    self.locked = locked
  }
}
