import AppKit
import EchoFront
import EchoWire
import Observation

/// Settings' recorder for the control shortcut: once asked, the next shortcut typed in Echo is taken, if it can take
/// control, and kept; one that can't is refused with why, and the recorder waits for another. Esc alone, or a second
/// click, stops it.
@Observable
final class ShortcutRecorder {
  // Whether it waits for a shortcut, and what the last key typed did.
  private var recording = ShortcutRecording()
  @ObservationIgnored private let preferences: Preferences
  @ObservationIgnored private let macOSKeeps: () -> Set<KeyChord>
  @ObservationIgnored private var monitor: Any?

  /// Creates the recorder, stopped.
  ///
  /// - Parameters:
  ///   - preferences: Where the shortcut is kept.
  ///   - macOSKeeps: Reads the shortcuts macOS has on now.
  init(preferences: Preferences, macOSKeeps: @escaping () -> Set<KeyChord>) {
    self.preferences = preferences
    self.macOSKeeps = macOSKeeps
  }

  isolated deinit {
    stop()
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
    let keeps = macOSKeeps()
    // Before the menus, so a shortcut one of them answers is refused rather than run.
    monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
      self?.take(event, macOSKeeps: keeps)
      return nil
    }
  }

  /// Gives the control shortcut back to ⌘Esc.
  func reset() {
    stop()
    preferences.controlShortcut = .standard
  }

  /// Stops waiting, as Settings closes or another window takes the keys.
  func stop() {
    if let monitor {
      NSEvent.removeMonitor(monitor)
    }
    monitor = nil
    recording.stop()
  }

  private func take(_ event: NSEvent, macOSKeeps: Set<KeyChord>) {
    let outcome = ShortcutTyped.of(
      keyCode: event.keyCode,
      character: event.characters(byApplyingModifiers: []),
      modifiers: Modifiers(event.modifierFlags),
      kept: macOSKeeps.union(ControlShortcut.macOSFallback),
      ownKeys: MenuKeys.macChords,
      ownChords: PaletteShortcut.chords
    )
    if let shortcut = recording.typed(outcome) {
      stop()
      preferences.controlShortcut = shortcut
    } else if !recording.isRecording {
      stop()
    }
  }
}
