import EchoModel

/// The control shortcut in Settings, a row on the Mac and a card on iOS: its keys, or while it records, what to
/// type and why the last key typed did nothing, with the way back to the shortcut the device starts with.
package enum ShortcutCardPresenter {
  /// The card.
  ///
  /// - Parameters:
  ///   - shortcut: The control shortcut kept.
  ///   - standard: The one the device starts with, which Use gives back.
  ///   - recording: Whether it records another.
  ///   - typed: What the last key typed while recording did.
  ///   - here: The device, which a refusal names the system of.
  /// - Returns: What the card draws.
  package static func card(
    _ shortcut: ControlShortcut,
    standard: ControlShortcut,
    recording: Bool,
    typed: ShortcutTyped?,
    here: Here
  ) -> ShortcutCardState {
    ShortcutCardState(
      keys: recording ? [ShortcutWords.typeShortcut] : shortcut.keys,
      spoken: recording ? ShortcutWords.typeShortcut : shortcut.shown,
      isRecording: recording,
      title: ShortcutWords.takeControl,
      detail: recording ? detail(typed, here: here) : nil,
      change: recording ? ShortcutWords.cancel : ShortcutWords.changeShortcut,
      changeLabel: recording ? ShortcutWords.cancel : ShortcutWords.changeShortcut,
      reset: shortcut == standard || recording ? nil : ShortcutWords.useShortcut(standard.shown)
    )
  }

  // Under the keys while it records: why the last key typed did nothing, else what to type.
  private static func detail(_ typed: ShortcutTyped?, here: Here) -> String {
    switch typed {
    case .refused(let shortcut, let refusal):
      ShortcutWords.refused(refusal, keys: shortcut.shown, here: here)
    case .typesNothing:
      ShortcutWords.typesNothing
    case .stop, .kept, nil:
      ShortcutWords.typeShortcutDetail
    }
  }
}
