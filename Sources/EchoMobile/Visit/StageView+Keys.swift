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
      let controlling = pane?.input.keys.isControlling == true
      #if DEBUG
        if controlling {
          StageTrace.write("can perform \(NSStringFromSelector(action))")
        }
      #endif
      let isPaste = action == #selector(UIResponderStandardEditActions.paste(_:))
      guard !PressRules.refuses(isPaste: isPaste, controlling: controlling) else {
        return false
      }
      return super.canPerformAction(action, withSender: sender)
    }

    // While controlling, every action but the paste stops here, so nothing above the stage, the hosting controller, the
    // scene or the app, performs the system's Quit, Copy or Undo for a key meant for the Mac, and the key reaches the
    // stage. While watching, the search goes on as ever.
    override func target(forAction action: Selector, withSender sender: Any?) -> Any? {
      let controlling = pane?.input.controlling == true
      #if DEBUG
        if controlling {
          StageTrace.write("target for \(NSStringFromSelector(action))")
        }
      #endif
      guard !PressRules.stops(action: NSStringFromSelector(action), controlling: controlling) else {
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
