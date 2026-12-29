import EchoFront
import EchoUI
import EchoWire

extension TalkEnd {
  /// The end a hardware key asks for while the person talks to type: Return types, Escape throws away; nil for any
  /// other.
  ///
  /// - Parameter press: The key.
  nonisolated init?(_ press: KeyPress) {
    switch HIDKeyCodes.code(press.usage) {
    case KeyCode.returnKey, KeyCode.enter: self = .type
    case KeyCode.escape: self = .discard
    default: return nil
    }
  }
}
