import EchoWire
import Foundation

/// The viewer's words for a system action the other Mac couldn't carry out. `name` is the other Mac's name.
extension ViewerWords {
  /// What happened, and what to do: the action's shortcut is off there, so turn it on; Apps, which is opened rather
  /// than typed, didn't open.
  ///
  /// - Parameters:
  ///   - action: The action.
  ///   - name: The other Mac's name.
  /// - Returns: The note.
  static func actionOff(_ action: SystemAction, on name: String) -> String {
    guard action != .apps else {
      return String(
        localized: "Apps didn't open on \(name).",
        comment: "Viewer: Apps, asked for from the keys row, didn't open on the other Mac; the name is the Mac's"
      )
    }
    return String(
      localized: """
        The shortcut for \(actionName(action)) is off on \(name). Turn it on in Keyboard Shortcuts, in \(name)'s \
        System Settings.
        """,
      comment: "Viewer: a gesture or key asked the other Mac for an action whose shortcut is off there; then its name"
    )
  }

  // The action as a sentence names it.
  private static func actionName(_ action: SystemAction) -> String {
    switch action {
    case .missionControl:
      String(localized: "Mission Control", comment: "Viewer: the Mac's Mission Control, in a sentence")
    case .appWindows:
      String(localized: "the app's windows", comment: "Viewer: the Mac's front app's windows, in a sentence")
    case .desktopRight:
      String(localized: "the desktop to the right", comment: "Viewer: moving to the Mac's next desktop, in a sentence")
    case .desktopLeft:
      String(localized: "the desktop to the left", comment: "Viewer: moving to the Mac's desktop before, in a sentence")
    case .showDesktop:
      String(localized: "Show Desktop", comment: "Viewer: the Mac's Show Desktop, in a sentence")
    case .apps:
      String(localized: "Apps", comment: "Viewer: the Mac's Apps, which shows every app, in a sentence")
    case .notificationCenter:
      String(localized: "Notification Center", comment: "Viewer: the Mac's Notification Center, in a sentence")
    case .lookUp:
      String(localized: "Look Up", comment: "Viewer: the Mac's Look Up, which defines a word, in a sentence")
    }
  }
}
