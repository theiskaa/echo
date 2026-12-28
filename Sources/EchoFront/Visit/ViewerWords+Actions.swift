import EchoWire
import Foundation

/// The viewer's words for a system action the other device couldn't carry out. `name` is that device's name.
extension ViewerWords {
  /// What happened, and what to do on a Mac where something can be done. A Mac never checks the arrows' actions, as it
  /// can't tell their shortcuts apart, so only a device without Mission Control or App Windows refuses those, and none
  /// refuses the desktops.
  ///
  /// - Parameters:
  ///   - action: The action.
  ///   - name: The other device's name.
  /// - Returns: The note; nil for an action no device refuses.
  static func actionOff(_ action: SystemAction, on name: String) -> String? {
    switch action {
    case .apps:
      String(
        localized: "Apps didn’t open on \(name). Try again, or open it from the Dock on \(name).",
        comment: "Viewer: Apps, asked for from the keys row, didn't open on the other Mac; the name is the Mac's"
      )
    case .showDesktop:
      didntWork(String(localized: "Show Desktop", comment: "Viewer: the Mac’s Show Desktop, in a sentence"), on: name)
    case .notificationCenter:
      didntWork(
        String(localized: "Notification Center", comment: "Viewer: the Mac’s Notification Center, in a sentence"),
        on: name
      )
    case .lookUp:
      // Keyboard Shortcuts lists no Look Up on macOS 27, so its shortcut can't be checked there.
      String(
        localized: "Look Up didn’t work on \(name). If \(name) is a Mac, right-click the word to look it up.",
        comment: "Viewer: a gesture or key asked for Look Up, which defines a word, and it didn’t work; the name, twice"
      )
    case .missionControl:
      String(
        localized: "Mission Control isn’t available on \(name).",
        comment: "Viewer: a gesture or key asked for Mission Control of a device that isn't a Mac; its name"
      )
    case .appWindows:
      String(
        localized: "App Windows isn’t available on \(name).",
        comment: "Viewer: a gesture or key asked for App Windows of a device that isn't a Mac; its name"
      )
    case .desktopRight, .desktopLeft:
      nil
    }
  }

  // Echo can't tell whether the other device is a Mac, the only one with a shortcut to check.
  private static func didntWork(_ action: String, on name: String) -> String {
    String(
      localized: """
        \(action) didn’t work on \(name). If \(name) is a Mac, check the shortcut in its System Settings, under \
        Keyboard Shortcuts.
        """,
      comment: "Viewer: a gesture or key asked for an action that didn't work; the action, then the name, twice"
    )
  }
}
