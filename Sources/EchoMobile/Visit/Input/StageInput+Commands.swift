import EchoFront
import EchoUI
import EchoWire

/// What goes to the Mac as one command rather than as keys held here. Each may move the Mac's focus from where waiting
/// text was typed for, and none can be fixed by what is typed after it.
extension StageInput {
  /// A system action, from a gesture or More's key for it: it goes for the Mac to carry out its own way, after Switch
  /// Apps' ⌘ comes up; no latch goes with it, and none is used up. It may move the Mac's focus from where waiting text
  /// was typed for.
  func systemAction(_ action: SystemAction) {
    // Look Up looks where the pointer is, which waits with everything else that lands at a place.
    guard controlling, action != .lookUp || !fence.awaits else {
      return
    }
    forgetTail()
    typedMayMove()
    keys.row { $0.interrupt(held: $1) }
    send(.systemAction(SystemActionRequest(action)))
  }

  /// Something the Mac named, opened from the palette: as a system action, it goes with no latch and may move the Mac's
  /// focus from where waiting text was typed for.
  ///
  /// - Parameter thing: What to open.
  /// - Returns: Whether it went, as it does while the Mac is controlled.
  func open(_ thing: OpenThing) -> Bool {
    guard controlling else {
      return false
    }
    forgetTail()
    typedMayMove()
    keys.row { $0.interrupt(held: $1) }
    send(.open(thing))
    return true
  }

  /// A menu item that sends the Mac a key with ⌘, as Switch Apps and Spotlight
  /// (``StageKeys/sendCommand(_:)``), which may move the Mac's focus from where waiting text was typed for.
  ///
  /// - Parameter code: The key.
  func sendCommand(_ code: UInt16) {
    guard controlling else {
      return
    }
    forgetTail()
    typedMayMove()
    keys.sendCommand(code)
  }

  /// One of the Mac's commands, from the panel over the pad or the menu (``StageKeys/run(_:)``), which may move the
  /// Mac's focus from where waiting text was typed for. One that edits text does nothing while Line owns the edits.
  ///
  /// - Parameter command: The command.
  func run(_ command: MacCommand) {
    guard controlling, !(lineEdits && MacCommandKeys.editsText(command)) else {
      return
    }
    forgetTail()
    typedMayMove()
    keys.run(command)
  }
}
