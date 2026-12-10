import Foundation

/// The words of the control shortcut's card in Settings, wherever it shows.
package enum ShortcutWords {
  package static let takeControl = String(
    localized: "Take or give back control",
    comment: "Settings: the control shortcut"
  )
  package static let typeShortcut = String(
    localized: "Type a shortcut",
    comment: "Settings: in place of the control shortcut's keys while it records"
  )
  package static let typesNothing = String(
    localized: "That key types nothing here. Try another.",
    comment: "Settings: under the control shortcut, after a key that types no character, as a dead key"
  )
  package static let typeShortcutDetail = String(
    localized: "With ⌘, ⌃ or ⌥. Esc stops.",
    comment: "Settings: under the control shortcut's keys while it records"
  )
  package static let changeShortcut = String(
    localized: "Change Shortcut…",
    comment: "Settings › Keyboard: records another control shortcut"
  )
  package static let cancel = String(
    localized: "Cancel",
    comment: "Settings › Keyboard: stops recording the control shortcut, keeping it as it was"
  )

  package static func useShortcut(_ keys: String) -> String {
    String(localized: "Use \(keys)", comment: "Settings: gives the control shortcut back to the first one, as ⌘Esc")
  }

  package static func refused(_ refusal: ControlShortcut.Refusal, keys: String, here: Here) -> String {
    switch (refusal, here) {
    case (.needsModifier, _):
      String(
        localized: "\(keys) needs ⌘, ⌃ or ⌥, so every other key still goes to the other Mac.",
        comment: "Settings: a control shortcut refused, with the shortcut typed"
      )
    case (.systemKeeps, .mac):
      String(
        localized: "macOS keeps \(keys) for itself.",
        comment: "Settings: a control shortcut refused, with the shortcut typed"
      )
    case (.systemKeeps, .iPad):
      String(
        localized: "iPadOS keeps \(keys) for itself.",
        comment: "Settings on iPad: a control shortcut refused, with the shortcut typed"
      )
    case (.echoUses, _):
      String(
        localized: "Echo's menus use \(keys).",
        comment: "Settings: a control shortcut refused, with the shortcut typed"
      )
    }
  }
}
