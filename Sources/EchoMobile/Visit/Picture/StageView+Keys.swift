#if os(iOS)
  import EchoFront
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
        secure()
        takeKeys()
        refreshMap()
      }
    }

    // The keyboard is for a password field, or no longer, or for Line, or no longer: one already up is laid out again
    // with the new settings.
    private func secure() {
      let secret = pane?.input.secret == true
      let line = pane?.input.line == true
      guard typer.isSecureTextEntry != secret || typer.line != line else {
        return
      }
      typer.isSecureTextEntry = secret
      typer.line = line
      if typer.isFirstResponder {
        typer.reloadInputViews()
      }
    }

    // Takes the keys, or stops taking them: only while the window is key, so another window's field keeps them, or
    // while its scene has no key window, as when a scene of the system's, the keyboard's, holds the key. While
    // the person types with the on-screen keyboard its text input (``StageTyping``) takes them in the stage's place,
    // and the keyboard comes; once they stop, the stage takes them back.
    private func takeKeys() {
      let taking = pane?.input.takesKeys == true
      let typing = taking && pane?.input.typing == true
      let taker: UIResponder = typing ? typer : self
      let canTake = window?.isKeyWindow == true || window?.windowScene?.keyWindow == nil
      if taking, !taker.isFirstResponder, window != nil, canTake {
        taker.becomeFirstResponder()
      } else if !taking {
        for view in [self, typer] where view.isFirstResponder {
          view.resignFirstResponder()
        }
      }
    }

    /// ⌘= while watching zooms in a step, beside the menu's ⌘+; while controlling it is the Mac's.
    override var keyCommands: [UIKeyCommand]? {
      guard pane?.input.controlling == false else {
        return nil
      }
      let key = MenuKeys.zoomInEqual.character
      let zoomIn = UIKeyCommand(input: key, modifierFlags: .command, action: #selector(zoomInPressed))
      zoomIn.wantsPriorityOverSystemBehavior = true
      return [zoomIn]
    }

    @objc private func zoomInPressed() {
      pane?.step(in: true)
    }
  }
#endif
