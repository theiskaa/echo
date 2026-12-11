#if os(iOS)
  import UIKit

  extension StageView {
    /// The stage takes the keys while a visit on it could be controlled, so the control shortcut and the modifier keys
    /// held are seen, and every key while controlling.
    override var canBecomeFirstResponder: Bool {
      pane?.input.takesKeys == true
    }

    /// Takes the keys, or stops taking them, on the main actor's next turn, as the input says then. Never at once:
    /// the text input taking them brings up the keyboard, whose frame the window lays out by, so inside a SwiftUI
    /// update or layout it would ask for that same update again. Asks made meanwhile are one.
    func askForKeys() {
      guard !keysAsked else {
        return
      }
      keysAsked = true
      // Unstructured: it runs once the update or event that asked has returned; the stage may be gone by then.
      Task { [weak self] in
        guard let self else {
          return
        }
        keysAsked = false
        takeKeys(pane?.input.takesKeys == true)
      }
    }

    // Takes the keys, or stops taking them: only while the window is key, so another window's field keeps them. While
    // the person types with the on-screen keyboard its text input (``StageTyping``) takes them in the stage's place,
    // and the keyboard comes; once they stop, the stage takes them back.
    private func takeKeys(_ taking: Bool) {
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
