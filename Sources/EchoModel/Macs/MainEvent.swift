/// What the person does in the views the Mac's main window and the window on iOS share.
public enum MainEvent: Equatable, Sendable {
  /// Chooses a row of the sidebar, whose page the card then shows.
  case select(SidebarItem)
  /// Enters or leaves full screen, from the header's button.
  case toggleFullScreen
  /// Hides or shows the sidebar, or shows it over the card.
  case toggleSidebar
  /// Puts away the sidebar shown over the card.
  case dismissSidebarOverlay
  /// Opens the Mac whose page shows, by its id.
  case open(id: String)
  /// Looks for the other Macs again.
  case lookAgain
  /// Something the person does in a visit: the header's controls, Disconnect, Cancel, a message's buttons.
  case viewer(ViewerEvent)
  /// Stays with the Mac shown, as the switch prompt asks.
  case stay
  /// Leaves the Mac shown for the one chosen.
  case confirmSwitch
  /// Starts changing a Mac's name, in place, or its name and icon in the editor.
  case edit(EditTarget, EditPlace)
  /// Something the person does while changing a Mac's name and icon.
  case editor(MacEditorEvent)
  /// Forgets a Mac opened from this device, from its page or its row's menu, once the person said Forget to the
  /// question: what the question's Forget sends, as in Settings.
  case forget(SettingsEvent)
  /// Something the person does in the introduction, over the window, until it is over.
  case introduction(IntroductionEvent)
}
