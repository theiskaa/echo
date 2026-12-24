import EchoModel

/// When the person's input goes to the other Mac: only during a visit, while controlling, with the window key, a live
/// picture, and nothing over it; and which keys are caught first, by the Mac's event tap or this device's stage.
package enum InputRoute {
  /// Which keys are caught first.
  package enum Caught: Equatable {
    /// None: the window isn't in front, or shows no Mac that can be controlled.
    case nothing
    /// The control shortcut alone, so no other app's shortcut takes it first.
    case toggle
    /// Every key, macOS's own shortcuts too.
    case everything
  }

  /// Whether control stopped for good, not for a moment: the person chose to watch, though the picture is paused, or
  /// the device is locked, asleep or switched to another user, or the visit is gone. A window behind, something over
  /// the picture or a pause that gives control back stops it only for a moment.
  ///
  /// - Parameters:
  ///   - focus: Whether the window has the person.
  ///   - chrome: What the window shows of the visit; nil while there is none.
  /// - Returns: Whether it did.
  package static func stopsForGood(_ focus: WindowFocus, _ chrome: ViewerChromeState?) -> Bool {
    guard let chrome else {
      return true
    }
    return focus.isAway || chrome.chosen != .controlling
  }

  /// Whether input goes to the other Mac now. The picture's view hears the pointer by where it is, not by what is
  /// drawn over it, so while something covers the picture, nothing goes.
  ///
  /// - Parameters:
  ///   - focus: Whether the window has the person: key, on the Space on screen, the device at its screen.
  ///   - chrome: What the window shows of the visit; nil while there is none.
  ///   - covered: Whether something covers the picture.
  /// - Returns: Whether keys, clicks and the clipboard go to the other Mac.
  package static func isControlling(_ focus: WindowFocus, _ chrome: ViewerChromeState?, covered: Bool) -> Bool {
    guard let chrome else {
      return false
    }
    return focus.hasPerson && !covered && reaches(chrome)
  }

  /// Whether the visit lets input reach the other Mac, whatever the window: while controlling a live picture, not one
  /// paused or replaced by a message.
  ///
  /// - Parameter chrome: What the window shows of the visit.
  /// - Returns: Whether it does.
  package static func reaches(_ chrome: ViewerChromeState) -> Bool {
    chrome.mode == .controlling && chrome.hasPicture && chrome.reconnecting == nil && chrome.message == nil
  }

  /// Whether every key is the other Mac's: while Control is chosen and its picture is in front with nothing of Echo's
  /// over it, a paused one too, over which a key goes nowhere. Only the control shortcut and ⌃⌘K are Echo's then; at
  /// any other moment its own keys are.
  ///
  /// - Parameters:
  ///   - chrome: What the window shows of the visit; nil while there is none.
  ///   - covered: Whether something covers the picture.
  /// - Returns: Whether they are.
  package static func keysAreTheirs(_ chrome: ViewerChromeState?, covered: Bool) -> Bool {
    guard let chrome, !covered else {
      return false
    }
    return chrome.chosen == .controlling && chrome.hasPicture && chrome.message == nil
  }

  /// Which keys are caught first: the control shortcut while the window is in front with a Mac that can be controlled,
  /// watching or controlling, and every key while controlling when the person lets Echo take macOS's shortcuts too.
  /// The shortcut is caught too while a paused picture would bring control back, so it can be given back, and while
  /// the picture is covered.
  ///
  /// - Parameters:
  ///   - focus: Whether the window has the person.
  ///   - chrome: What the window shows of the visit; nil while there is none, when nothing is caught.
  ///   - systemShortcuts: Whether system shortcuts go to the other Mac.
  ///   - covered: Whether something covers the picture.
  /// - Returns: What is caught first.
  package static func caught(_ focus: WindowFocus, _ chrome: ViewerChromeState?, systemShortcuts: Bool, covered: Bool)
    -> Caught
  {
    guard let chrome else {
      return .nothing
    }
    if isControlling(focus, chrome, covered: covered) {
      return systemShortcuts ? .everything : .toggle
    }
    return focus.hasPerson && chrome.hasPicture && (chrome.canControl || chrome.controlReturns) ? .toggle : .nothing
  }
}
