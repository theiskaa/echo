import AppKit
import EchoFront
import EchoLink
import EchoWire

extension KeyCapture {
  /// What to do with a key event the tap caught.
  enum Decision: Equatable {
    /// Leave it to this Mac.
    case pass
    /// Turn the tap back on: keys went to this Mac while it was off, so what is held there is let go.
    case resume
    /// Send it to the shared Mac.
    case send(Key, isPaste: Bool)
    /// Take control or give it back.
    case toggle
    /// Open the command palette.
    case palette
    /// Drop it.
    case swallow
    /// Drop a key's up whose down never went, as the control shortcut's.
    case lift(UInt16)
    /// Leave a key's up to this Mac, as it is meant for another app's panel, and stop the key repeating here.
    case passLift(UInt16)
    /// Leave it to this Mac, as it is meant for another app's panel, and offer it to the shared Mac: a key's up or a
    /// modifier's change goes there only for a key whose down went there, so nothing stays down there; any other key
    /// stops the key held repeating there.
    case passSend(Key)
  }

  /// What to do with a key event the tap caught.
  ///
  /// - Parameters:
  ///   - type: Its type.
  ///   - event: The event.
  ///   - everything: Whether every key is caught, or the control shortcut alone.
  ///   - shortcut: The control shortcut.
  ///   - press: The shortcut's key, from its press here to its key up, kept from one event to the next.
  /// - Returns: Whether to pass it to this Mac, send it to the shared Mac, take or give back control, open the palette,
  ///   or swallow it.
  nonisolated static func decide(
    _ type: CGEventType,
    _ event: CGEvent,
    everything: Bool,
    shortcut: ControlShortcut,
    press: inout ShortcutPress
  ) -> Decision {
    switch type {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
      return .resume
    case .keyDown, .keyUp, .flagsChanged:
      break
    default:
      return .pass
    }
    // Echo's own posts, as when this Mac shares and views itself, are never caught again.
    guard event.getIntegerValueField(.eventSourceUserData) != InputTag.value else {
      return .pass
    }
    let code = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
    let flags = NSEvent.ModifierFlags(rawValue: UInt(event.flags.rawValue))
    // Keys meant for another app's panel, such as Spotlight opened from its menu bar icon, go to it. They are offered
    // to the shared Mac too, however many keys are caught, as a key's down may have gone there, by the tap or the
    // picture, before the panel took the keys: only such a key's up goes. The shortcut's key coming up there is no
    // longer held here.
    let target = event.getIntegerValueField(.eventTargetUnixProcessID)
    guard target == 0 || target == Int64(getpid()) else {
      if type == .keyUp, !press.sends(code, down: false, isRepeat: false) {
        return .passLift(code)
      }
      let key =
        type == .flagsChanged
        ? InputMapping.modifierKey(code: code, flags: flags)
        : InputMapping.key(code: code, down: type == .keyDown, flags: flags)
      return key.map { .passSend($0) } ?? .pass
    }
    // The shortcut is told by its key's first down alone: it switches once, and its repeats and its key up are
    // swallowed, so nothing else sees half of it, even once its modifiers are let go first. A key whose down went as
    // itself stays itself: modifiers pressed after it never make its repeats or its up the shortcut's. A fresh press
    // of its key alone is that key's own.
    // Only a key down is ever a repeat, read once. Only the shortcut's key and ⌃⌘K's are matched against it.
    let down = type == .keyDown
    let repeated = down && event.getIntegerValueField(.keyboardEventAutorepeat) != 0
    if type != .flagsChanged {
      if down, code == shortcut.keyCode, shortcut.matches(code, InputMapping.modifiers(flags)),
        press.pressed(code, isRepeat: repeated)
      {
        return .toggle
      }
      // ⌃⌘K is told as the shortcut is, only while every key is caught: otherwise the picture or the menu answers it.
      let palette = PaletteShortcut.controlling
      if everything, down, code == palette.keyCode, palette.matches(code, InputMapping.modifiers(flags)),
        press.pressed(code, isRepeat: repeated)
      {
        return .palette
      }
      if !press.sends(code, down: down, isRepeat: repeated) {
        return down ? .swallow : .lift(code)
      }
    }
    guard everything else {
      return .pass
    }
    // This Mac's own repeats never go: the shared Mac's pace makes them there.
    if repeated {
      return .swallow
    }
    // Characters are read only for a key down with ⌘, the only kind that can be the paste.
    let typed = type == .keyDown && flags.contains(.command) ? NSEvent(cgEvent: event) : nil
    let isPaste = InputMapping.isPaste(typed?.characters(byApplyingModifiers: .command), flags)
    let key =
      type == .flagsChanged
      ? InputMapping.modifierKey(code: code, flags: flags)
      : InputMapping.key(code: code, down: type == .keyDown, flags: flags)
    return key.map { .send($0, isPaste: isPaste) } ?? .swallow
  }
}
