#if os(iOS)
  import UIKit

  extension StageView {
    /// The stage takes the keys while a visit on it could be controlled, so the control shortcut and the modifier keys
    /// held are seen, and every key while controlling.
    override var canBecomeFirstResponder: Bool {
      pane?.input.takesKeys == true
    }

    /// No editing gestures or menus of the system's: the stage is the Mac's screen, not text.
    override var editingInteractionConfiguration: UIEditingInteractionConfiguration {
      .none
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = pane?.input.keys.began(presses) ?? presses
      if !passing.isEmpty {
        super.pressesBegan(passing, with: event)
      }
    }

    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = pane?.input.keys.ended(presses) ?? presses
      if !passing.isEmpty {
        super.pressesEnded(passing, with: event)
      }
    }

    // A press the system cancelled, as when the scene left with its key held, ends as one let go, so its up goes.
    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
      let passing = pane?.input.keys.ended(presses) ?? presses
      if !passing.isEmpty {
        super.pressesCancelled(passing, with: event)
      }
    }

    // While controlling, only the paste is the stage's, so nothing of the system's answers a press meant for the Mac;
    // while watching, the paste isn't, as nothing here takes it.
    override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
      let isPaste = action == #selector(UIResponderStandardEditActions.paste(_:))
      guard !PressRules.refuses(isPaste: isPaste, controlling: pane?.input.keys.isControlling == true) else {
        return false
      }
      return super.canPerformAction(action, withSender: sender)
    }

    // While controlling, the system's own actions stop here, but for the paste, so none of the views behind answers a
    // key meant for the Mac.
    override func target(forAction action: Selector, withSender sender: Any?) -> Any? {
      let controlling = pane?.input.controlling == true
      guard !PressRules.stops(action: action.description, controlling: controlling) else {
        return nil
      }
      return super.target(forAction: action, withSender: sender)
    }

    /// Takes the keys, or stops taking them, as the input says: only while the window is key, so another window's
    /// field keeps them.
    ///
    /// - Parameter taking: Whether the stage takes them.
    func takeKeys(_ taking: Bool) {
      if taking, !isFirstResponder, window?.isKeyWindow == true {
        becomeFirstResponder()
      } else if !taking, isFirstResponder {
        resignFirstResponder()
      }
    }
  }
#endif
