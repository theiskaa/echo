/// What the person does in the Mac's main window.
public enum MainWindowEvent: Equatable, Sendable {
  /// What the views it shares with the window on iOS send.
  case main(MainEvent)
  /// What the menu bar panel also does, from the sidebar: sharing on or off, Stop, a callout's button, Settings or
  /// Setup.
  case panel(PanelEvent)
}
