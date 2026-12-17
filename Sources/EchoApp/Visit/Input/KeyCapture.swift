import AppKit
import Carbon.HIToolbox
import EchoFront
import EchoHost
import EchoLink
import EchoWire

/// While on, every key goes to the shared Mac, the ones macOS would take for itself too (⌘Tab, ⌘Space, Mission
/// Control): an event tap catches keys before macOS acts on them, and symbolic hot key mode pauses macOS's own
/// shortcuts. Both need Accessibility on this Mac. The control shortcut stays this Mac's: it takes control or gives it
/// back. So does ⌃⌘K, which opens the command palette, while ⌘K goes to the shared Mac.
///
/// It can also catch the control shortcut alone, while watching, so another app's shortcut on the same keys can't take
/// it first and leave control one-way; every other key goes on as usual.
@MainActor
@safe
final class KeyCapture {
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

  private let isAllowed: () -> Bool
  private let shortcut: () -> ControlShortcut
  private let onKey: (Key, _ isPaste: Bool) -> Void
  private let onToggle: () -> Void
  private let onPalette: () -> Void
  private let onLift: (UInt16) -> Void
  private let onForeign: (Key) -> Void
  private let onResume: () -> Void
  // Whether every key is caught, or the control shortcut alone.
  private var everything = false
  // The control shortcut's key, from its press here to its key up.
  private var press = ShortcutPress()
  private var tap: CFMachPort?
  private var source: CFRunLoopSource?
  @unsafe private var hotKeys: UnsafeMutableRawPointer?

  /// Creates the capture, off.
  ///
  /// - Parameters:
  ///   - isAllowed: Whether this Mac lets Echo catch keys now.
  ///   - shortcut: The control shortcut as the person has it now.
  ///   - onKey: Receives each key, and whether it is the ⌘V that pastes.
  ///   - onToggle: Called for the control shortcut, to take control or give it back.
  ///   - onPalette: Called for ⌃⌘K while every key is caught, to open the command palette.
  ///   - onLift: Called for a key's up that is dropped, as its down never went, so nothing repeats it.
  ///   - onForeign: Receives a key's up or a modifier's change meant for another app's panel.
  ///   - onResume: Called as the tap macOS turned off is turned back on, as keys went to this Mac meanwhile.
  init(
    isAllowed: @escaping () -> Bool = { AXIsProcessTrusted() },
    shortcut: @escaping () -> ControlShortcut,
    onKey: @escaping (Key, _ isPaste: Bool) -> Void,
    onToggle: @escaping () -> Void,
    onPalette: @escaping () -> Void = {},
    onLift: @escaping (UInt16) -> Void = { _ in },
    onForeign: @escaping (Key) -> Void = { _ in },
    onResume: @escaping () -> Void = {}
  ) {
    self.isAllowed = isAllowed
    self.shortcut = shortcut
    self.onKey = onKey
    self.onToggle = onToggle
    self.onPalette = onPalette
    self.onLift = onLift
    self.onForeign = onForeign
    self.onResume = onResume
  }

  /// Whether keys are caught now.
  var isCatching: Bool {
    tap != nil
  }

  /// Whether the control shortcut's key is down, from its press here to its key up.
  var holdsShortcut: Bool {
    press.isHeld
  }

  /// The shortcuts macOS has on now, which the control shortcut can't take; empty when they can't be read.
  static func macOSShortcuts() -> Set<KeyChord> {
    KeyChord.shortcuts(SymbolicHotKeys.read() ?? [])
  }

  isolated deinit {
    stop()
  }

  /// Starts catching keys, or changes which; without Accessibility, as when it is turned off during a visit, stops.
  ///
  /// - Parameter everything: Whether every key is caught, or the control shortcut alone.
  func start(everything: Bool) {
    guard isAllowed() else {
      stop()
      return
    }
    if tap == nil {
      addTap()
    }
    guard tap != nil else {
      return
    }
    self.everything = everything
    // macOS's own shortcuts are paused only while every key goes to the shared Mac.
    if everything, unsafe hotKeys == nil {
      unsafe hotKeys = PushSymbolicHotKeyMode(OptionBits(kHIHotKeyModeAllDisabled))
    } else if !everything, let hotKeys = unsafe hotKeys {
      unsafe PopSymbolicHotKeyMode(hotKeys)
      unsafe self.hotKeys = nil
    }
  }

  private func addTap() {
    let mask = [CGEventType.keyDown, .keyUp, .flagsChanged]
      .reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
    // Unsafe: the tap is handed this object without retaining it; `stop()` removes the tap before the object goes.
    let me = unsafe Unmanaged.passUnretained(self)
      .toOpaque()
    guard
      let tap = unsafe CGEvent.tapCreate(
        tap: .cgSessionEventTap,
        place: .headInsertEventTap,
        options: .defaultTap,
        eventsOfInterest: mask,
        callback: { _, type, event, info in
          // The tap is on the main run loop, so this runs on the main thread.
          guard let info = unsafe info else {
            return unsafe Unmanaged.passUnretained(event)
          }
          let capture = unsafe Unmanaged<KeyCapture>.fromOpaque(info)
            .takeUnretainedValue()
          let decision = MainActor.assumeIsolated {
            KeyCapture.decide(
              type,
              event,
              everything: capture.everything,
              shortcut: capture.shortcut(),
              press: &capture.press
            )
          }
          switch decision {
          case .pass:
            return unsafe Unmanaged.passUnretained(event)
          case .resume:
            MainActor.assumeIsolated { capture.resume() }
            return unsafe Unmanaged.passUnretained(event)
          case .send(let key, let isPaste):
            MainActor.assumeIsolated { capture.onKey(key, isPaste) }
            return nil
          case .toggle:
            // Unstructured: the switch runs once the tap has returned, as it changes what the tap catches.
            Task { @MainActor in capture.onToggle() }
            return nil
          case .palette:
            // Unstructured: the palette opens once the tap has returned, as its window taking the keys stops the tap.
            Task { @MainActor in capture.onPalette() }
            return nil
          case .swallow:
            return nil
          case .lift(let code):
            MainActor.assumeIsolated { capture.onLift(code) }
            return nil
          case .passLift(let code):
            MainActor.assumeIsolated { capture.onLift(code) }
            return unsafe Unmanaged.passUnretained(event)
          case .passSend(let key):
            MainActor.assumeIsolated { capture.onForeign(key) }
            return unsafe Unmanaged.passUnretained(event)
          }
        },
        userInfo: me
      )
    else {
      return
    }
    let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
    CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    self.tap = tap
    self.source = source
  }

  /// Stops catching keys and gives macOS its shortcuts back.
  func stop() {
    if let hotKeys = unsafe hotKeys {
      unsafe PopSymbolicHotKeyMode(hotKeys)
    }
    unsafe hotKeys = nil
    if let tap {
      CGEvent.tapEnable(tap: tap, enable: false)
      CFMachPortInvalidate(tap)
    }
    if let source {
      CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
    }
    tap = nil
    source = nil
    press = ShortcutPress()
  }

  /// macOS turned the tap off, as it does a slow one: it is turned back on rather than lose the keys. The keys that
  /// went to this Mac meanwhile may have been ups, so what was held is let go.
  func resume() {
    if let tap {
      CGEvent.tapEnable(tap: tap, enable: true)
    }
    onResume()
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
