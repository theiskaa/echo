import EchoFront
import EchoWire
import Observation

/// Settings' recorder for the control shortcut on iOS: once asked, the next shortcut typed while Settings shows is
/// taken, if it can take control, and kept; one that can't is refused with why, and the recorder waits for another
/// (``ShortcutRecording``). Esc alone, or Cancel, stops it; so does ⌘. while the person has it go as Esc, as on a
/// keyboard with no Esc key, and with that off ⌘. is refused as the shortcut iPadOS keeps. iOS gives a press to the
/// view that is first responder rather than to the window before every view, so a view (``ShortcutResponder``) takes
/// the keys while it records and hands each press here, read as the stage reads them (``PressReader``).
@Observable
final class MobileShortcutRecorder {
  // Whether it waits for a shortcut, and what the last key typed did.
  private var recording = ShortcutRecording()
  @ObservationIgnored private let preferences: MobilePreferences
  @ObservationIgnored private var reader = PressReader()

  /// Creates the recorder, stopped.
  ///
  /// - Parameter preferences: Where the shortcut is kept.
  init(preferences: MobilePreferences) {
    self.preferences = preferences
  }

  /// Whether it waits for a shortcut.
  var isRecording: Bool {
    recording.isRecording
  }

  /// What the last key typed while it waits did, when it waits on.
  var last: ShortcutTyped? {
    recording.last
  }

  /// Starts waiting for a shortcut, or stops if it waits.
  func toggle() {
    guard !isRecording else {
      stop()
      return
    }
    recording.start()
  }

  /// Gives the control shortcut back to the one iOS starts with.
  func reset() {
    stop()
    preferences.controlShortcut = .mobileStandard
  }

  /// Stops waiting, as Settings closes.
  func stop() {
    recording.stop()
    reader.forget()
  }

  /// A key went down in the view taking the keys.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether the recorder took it; while it doesn't record, it takes none.
  func began(_ press: KeyPress) -> Bool {
    guard isRecording, let read = reader.read(press, down: true, periodEscapes: preferences.periodEscapes) else {
      return false
    }
    guard !read.isModifier else {
      return true
    }
    let outcome = ShortcutTyped.of(
      keyCode: read.code,
      character: read.character,
      modifiers: read.modifiers,
      kept: ControlShortcut.iOSKept,
      ownKeys: MobileMenuKeys.chords
    )
    if let shortcut = recording.typed(outcome) {
      preferences.controlShortcut = shortcut
    }
    if !isRecording {
      reader.forget()
    }
    return true
  }

  /// A key came up, or its press was cancelled, in the view taking the keys.
  ///
  /// - Parameter press: The press.
  /// - Returns: Whether the recorder took it.
  func ended(_ press: KeyPress) -> Bool {
    _ = reader.read(press, down: false)
    return isRecording
  }
}
