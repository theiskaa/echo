import EchoFront
import EchoWire
import Observation

/// Settings' recorder for the control shortcut on iOS: once asked, the next shortcut typed while Settings shows is
/// taken, if it can take control, and kept; one that can't is refused with why, and the recorder waits for another.
/// Esc alone, or Cancel, stops it. iOS gives a press to the view that is first responder rather than to the window
/// before every view, so a view (``ShortcutResponder``) takes the keys while it records and hands each press here.
@Observable
final class MobileShortcutRecorder {
  /// Whether it waits for a shortcut.
  private(set) var isRecording = false
  /// What the last key typed while it waits did, when it waits on.
  private(set) var last: ShortcutTyped?
  @ObservationIgnored private let preferences: MobilePreferences
  // The modifier keys held, as their own presses showed them, so ⌘., which iPadOS gives as a bare Escape, is ⌘.
  @ObservationIgnored private var held = ModifierKeys()

  /// Creates the recorder, stopped.
  ///
  /// - Parameter preferences: Where the shortcut is kept.
  init(preferences: MobilePreferences) {
    self.preferences = preferences
  }

  /// Starts waiting for a shortcut, or stops if it waits.
  func toggle() {
    guard !isRecording else {
      stop()
      return
    }
    isRecording = true
  }

  /// Gives the control shortcut back to the one iOS starts with.
  func reset() {
    stop()
    preferences.controlShortcut = .mobileStandard
  }

  /// Stops waiting, as Settings closes.
  func stop() {
    isRecording = false
    last = nil
    held = ModifierKeys()
  }

  /// A key went down in the view taking the keys.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether the recorder took it; while it doesn't record, it takes none.
  func began(_ press: StagePress) -> Bool {
    guard isRecording, let code = HIDKeyCodes.code(press.usage) else {
      return false
    }
    let flags = ModifierKeys.modifiers(press.flags)
    if ModifierKeys.isModifier(code) {
      _ = held.note(code, down: true, flags: flags)
      return true
    }
    let modifiers = PressRules.modifiers(
      usage: press.usage,
      isEscape: press.isEscape,
      flags: flags,
      held: held.modifiers
    )
    // The period key that iPadOS made an Escape types a period.
    let character = press.isEscape && code == KeyCode.period ? "." : MobileKeyCharacters.mac(press.characters)
    let outcome = ShortcutTyped.of(
      keyCode: code,
      character: character,
      modifiers: modifiers,
      kept: ControlShortcut.iOSKept,
      ownKeys: MobileMenuKeys.chords
    )
    switch outcome {
    case .stop:
      stop()
    case .typesNothing, .refused:
      last = outcome
    case .kept(let shortcut):
      stop()
      preferences.controlShortcut = shortcut
    }
    return true
  }

  /// A key came up, or its press was cancelled, in the view taking the keys.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether the recorder took it.
  func ended(_ press: StagePress) -> Bool {
    guard let code = HIDKeyCodes.code(press.usage) else {
      return isRecording
    }
    if ModifierKeys.isModifier(code) {
      _ = held.note(code, down: false, flags: ModifierKeys.modifiers(press.flags))
    }
    return isRecording
  }
}
