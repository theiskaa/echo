import Carbon.HIToolbox
import EchoWire

/// When this Mac's key repeat settings are read again for the viewer: at the first key that goes down after every key
/// the viewer sent was up, as a person changes them in System Settings between presses, never while a key is held.
/// Caps Lock is not held: the viewer sends it down while it is on, however long ago it was pressed. Pure.
struct RepeatCheck: Equatable {
  private static let capsLock = UInt16(kVK_CapsLock)

  private var down: Set<UInt16> = []

  /// Notes one message posted from the viewer.
  ///
  /// - Parameter message: The message.
  /// - Returns: Whether the settings are read again now.
  mutating func posted(_ message: InputMessage) -> Bool {
    switch message {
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

  /// Nothing the viewer sent is held here any more, as the screen locked and every key was let go.
  mutating func forget() {
    down = []
  }
}
