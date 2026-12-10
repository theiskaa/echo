#if os(iOS)
  import UIKit

  extension StagePress {
    /// The press as UIKit gave it, if it is a key's.
    ///
    /// - Parameter press: The press.
    init?(_ press: UIPress) {
      guard let key = press.key else {
        return nil
      }
      self.init(
        usage: key.keyCode.rawValue,
        flags: key.modifierFlags.rawValue,
        characters: key.charactersIgnoringModifiers,
        time: .seconds(press.timestamp)
      )
    }
  }
#endif
