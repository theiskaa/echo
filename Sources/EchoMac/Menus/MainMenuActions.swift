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
  /// Gives the visit one of the menu's commands: Take Control, Stats, a scale or the way out.
  var send: (ViewerEvent) -> Void
  /// Hears the visited Mac's sound, or mutes it, as the speaker over the picture does.
  var sound: () -> Void
  /// Zooms the picture a step: in, or out.
  var zoom: (Bool) -> Void
  /// Whether the main window's sidebar shows, while that window is key; nil while it isn't.
  var sidebarShown: () -> Bool?
  /// Shows or hides that sidebar.
  var toggleSidebar: () -> Void
  /// The section Settings shows and whether Back and Forward go anywhere, while Settings is key; nil while it isn't.
  var settingsMenu: () -> SettingsMenuState?
  /// Turns Settings to a section, or back or forward.
  var settingsSend: (SettingsEvent) -> Void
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
  /// Opens the command palette over the main window, or closes it.
  var palette: () -> Void = {}
  /// Whether the palette's item applies now: while the main window is key or the palette is open.
  var paletteApplies: () -> Bool = { false }
  /// The palette's key now: ⌘K, or ⌃⌘K while the keys go to the other Mac.
  var paletteChord: @MainActor () -> MenuChord = { PaletteShortcut.menu }
  /// Whether the main window shows the pair page or the question before it already, whatever is over it.
  var pairingShows: () -> Bool = { false }
  /// Brings the main window forward on the pair page.
  var addMac: () -> Void = {}
  /// Whether Pair… applies now: not with the pair page, or the question before it, in front, nor while a page of the
  /// introduction shows.
  var addMacApplies: () -> Bool = { false }
  /// Opens the Mac chosen in the main window.
  var open: () -> Void = {}
  /// Whether Open applies now: while the main window is key and its Mac can be opened.
  var openApplies: () -> Bool = { false }
  /// Looks for the other Macs once more.
  var lookAgain: () -> Void = {}
  /// Whether Look Again applies now, where the palette's item does: with no picture and no page of the introduction on
  /// the main window, and no look under way.
  var lookAgainApplies: () -> Bool = { false }
  /// Opens the user guide on the web.
  var openGuide: () -> Void = {}
  /// Opens the page on getting help with Echo on the web.
  var openSupport: () -> Void = {}
}
