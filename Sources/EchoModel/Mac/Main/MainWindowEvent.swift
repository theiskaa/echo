/// What the person does in the Mac's main window.
public enum MainWindowEvent: Equatable, Sendable {
  /// What the views it shares with the window on iOS send.
  case main(MainEvent)
  /// What the menu bar panel does, from the sidebar: sharing on or off, Stop, a callout's button, Settings;
  /// and a callout's that only the sidebar has, which turns on a permission or reopens Echo.
  case panel(PanelEvent)
  /// Show Code on the pair page: shows the code an iPhone or iPad scans to pair, turning sharing on first where it is
  /// off, as its row says.
  case showCode
  /// Open System Settings on the pair page: opens the list where the person turns Local Network on for Echo.
  case openLocalNetwork
  /// A double-click on this Mac's row, or Pair at its end: presses the button that opens it, which the click before
  /// it brought up.
  case press(row: String)
  /// Chooses the row ↑ or ↓ came to, which leaves the sidebar where it is, so the next press goes on from there.
  case step(to: SidebarItem)
}
