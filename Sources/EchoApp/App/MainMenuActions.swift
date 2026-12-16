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
  /// Hears the visited Mac's sound, or mutes it, as the speaker over the picture does.
  var sound: () -> Void
  /// Shows the picture at a scale.
  var scale: (ViewerScale) -> Void
  /// Zooms the picture a step: in, or out.
  var zoom: (Bool) -> Void
  /// Whether the sidebar shows, in Settings or the main window, whichever is key; nil when neither is.
  var sidebarShown: () -> Bool?
  /// Shows or hides that sidebar.
  var toggleSidebar: () -> Void
  /// Brings the main window forward.
  var showWindow: () -> Void
  /// The name of the menu named for the visited Mac; nil without a visit under way.
  var macName: @MainActor () -> String?
  /// Whether that menu's items reach the Mac now, and why not; nil without a visit under way.
  var macAvailability: () -> MacItemsAvailability?
  /// Sends one of the Mac's commands there.
  var run: (MacCommand) -> Void
  /// Opens the Mac's Spotlight.
  var spotlight: () -> Void
  /// "Disconnect", or "Cancel" before the Mac let this one in.
  var leaveTitle: () -> String?
  /// Ends the visit.
  var leave: () -> Void
}
