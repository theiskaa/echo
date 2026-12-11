#if os(iOS)
  import UIKit

  extension StageView {
    /// The stage takes the keys while a visit on it could be controlled, so the control shortcut and the modifier keys
    /// held are seen, and every key while controlling.
    override var canBecomeFirstResponder: Bool {
      pane?.input.takesKeys == true
    }

    /// Takes the keys, or stops taking them, as the input says: only while the window is key, so another window's
    /// field keeps them. While the person types with the on-screen keyboard its text input (``StageTyping``) takes
    /// them in the stage's place, and the keyboard comes; once they stop, the stage takes them back.
    ///
    /// - Parameter taking: Whether the stage takes them.
    func takeKeys(_ taking: Bool) {
      let typing = taking && pane?.input.typing == true
      let taker: UIResponder = typing ? typer : self
      if taking, !taker.isFirstResponder, window?.isKeyWindow == true {
        taker.becomeFirstResponder()
      } else if !taking {
        for view in [self, typer] where view.isFirstResponder {
          view.resignFirstResponder()
        }
      }
    }
  }
#endif
