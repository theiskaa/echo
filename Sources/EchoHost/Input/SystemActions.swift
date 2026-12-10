import Carbon.HIToolbox
import EchoWire
import Foundation

/// How this Mac carries out each system action, with Apple's own default shortcuts ("Mac keyboard shortcuts"): Apps
/// by opening it, as its Globe key shortcut may not act when posted; the rest by their shortcut. Show Desktop,
/// Notification Center and Look Up are judged against the shortcuts macOS lists, which hold each of their chords once.
/// Mission Control, the app's windows and the desktops can't be: since macOS 15 the window tiling shortcuts sit on the
/// same arrow chords, so the list can't tell whether theirs is on, and they go unchecked. Pure.
enum SystemActions {
  /// How an action is carried out.
  enum Route: Equatable {
    /// Opening the app at this place.
    case open(URL)
    /// Posting this shortcut; first judged against macOS's list when `judged`.
    case post(SystemShortcut, judged: Bool)
  }

  // Apps, as it is on every Mac since macOS 26.
  private static let apps = URL(filePath: "/System/Applications/Apps.app")

  /// How an action is carried out.
  ///
  /// - Parameter action: The action.
  /// - Returns: Its route.
  static func route(_ action: SystemAction) -> Route {
    switch action {
    // A real arrow key's events carry fn, and the list gives these with it; they go without, as a viewer's arrows
    // already do, so no fn is left in the session for the person at this Mac.
    case .missionControl: .post(shortcut(kVK_UpArrow, .control), judged: false)
    case .appWindows: .post(shortcut(kVK_DownArrow, .control), judged: false)
    case .desktopRight: .post(shortcut(kVK_RightArrow, .control), judged: false)
    case .desktopLeft: .post(shortcut(kVK_LeftArrow, .control), judged: false)
    case .showDesktop: .post(shortcut(kVK_F11, .function), judged: true)
    case .apps: .open(apps)
    case .notificationCenter: .post(shortcut(kVK_ANSI_N, .function), judged: true)
    case .lookUp: .post(shortcut(kVK_ANSI_D, [.control, .command]), judged: true)
    }
  }

  /// Whether the action acts on the display macOS takes as active, which follows the pointer when displays have their
  /// own desktops: the pointer goes onto the display shown first, so what moves is what the viewer sees.
  ///
  /// - Parameter action: The action.
  /// - Returns: Whether it does.
  static func followsPointer(_ action: SystemAction) -> Bool {
    switch action {
    case .missionControl, .appWindows, .desktopRight, .desktopLeft, .showDesktop: true
    case .apps, .notificationCenter, .lookUp: false
    }
  }

  private static func shortcut(_ code: Int, _ modifiers: Modifiers) -> SystemShortcut {
    SystemShortcut(code: UInt16(code), modifiers: modifiers)
  }
}
