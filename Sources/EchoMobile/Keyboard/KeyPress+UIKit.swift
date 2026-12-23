#if os(iOS)
  import UIKit

  extension KeyPress {
    /// The press as UIKit gave it, if it is a key's.
    init?(_ press: UIPress) {
      guard let key = press.key else {
        return nil
      }
      self.init(
        usage: key.keyCode.rawValue,
        flags: key.modifierFlags.rawValue,
        characters: key.charactersIgnoringModifiers,
        typed: key.characters,
        time: .seconds(press.timestamp)
      )
    }
  }
#endif
