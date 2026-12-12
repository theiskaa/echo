import EchoFront
import EchoUI

/// What the main menu's own items read and do; the rest are AppKit's, sent down the responder chain.
struct MainMenuActions {
  /// Opens Settings.
  var settings: () -> Void
  /// Checks for a newer Echo.
  var checkUpdates: () -> Void
  /// What the View menu shows of the visit on the main window's card; nil without one.
  var viewer: () -> ViewerMenuState?
  /// The shortcut that takes control and gives it back, as the person has it now.
  var controlShortcut: @MainActor () -> ControlShortcut
  /// Takes control of the other Mac, or gives it back.
  var control: () -> Void
  /// Shows or hides the visit's stats.
  var stats: () -> Void
  /// Shows the picture at a scale.
  var scale: (ViewerScale) -> Void
  /// Whether the sidebar shows, in Settings or the main window, whichever is key; nil when neither is.
  var sidebarShown: () -> Bool?
  /// Shows or hides that sidebar.
  var toggleSidebar: () -> Void
  /// Brings the main window forward.
  var showWindow: () -> Void
}
