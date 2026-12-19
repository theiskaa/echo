import EchoWire
import Foundation

/// The viewer's words for a system action the other Mac couldn't carry out. `name` is the other Mac's name.
extension ViewerWords {
  /// What happened, and what to do: Apps, which is opened rather than typed, didn't open, so open it there; the
  /// shortcut of an action the Mac checks is off there, so turn it on. The Mac never checks the arrows' actions, as it
  /// can't tell their shortcuts apart, so it never refuses them, and they have no words.
  ///
  /// - Parameters:
  ///   - action: The action.
  ///   - name: The other Mac's name.
  /// - Returns: The note; nil for an action the Mac never refuses.
  static func actionOff(_ action: SystemAction, on name: String) -> String? {
    switch action {
    case .apps:
      String(
        localized: "Apps didn't open on \(name). Try again, or open it from the Dock on \(name).",
        comment: "Viewer: Apps, asked for from the keys row, didn't open on the other Mac; the name is the Mac's"
      )
    case .showDesktop:
      shortcutOff(String(localized: "Show Desktop", comment: "Viewer: the Mac's Show Desktop, in a sentence"), on: name)
    case .notificationCenter:
      shortcutOff(
        String(localized: "Notification Center", comment: "Viewer: the Mac's Notification Center, in a sentence"),
        on: name
      )
    case .lookUp:
      shortcutOff(
        String(localized: "Look Up", comment: "Viewer: the Mac's Look Up, which defines a word, in a sentence"),
        on: name
      )
    case .missionControl, .appWindows, .desktopRight, .desktopLeft:
      nil
    }
  }

  // An action whose shortcut is off on the other Mac, and where to turn it on.
  private static func shortcutOff(_ action: String, on name: String) -> String {
    String(
      localized: """
        The shortcut for \(action) is off on \(name). Turn it on in Keyboard Shortcuts, in \(name)'s System \
        Settings.
        """,
      comment: "Viewer: a gesture or key asked the other Mac for an action whose shortcut is off there; then its name"
    )
  }
}
