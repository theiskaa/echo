/// What the person does in the panel.
public enum PanelEvent: Equatable, Sendable {
  /// Turns sharing on or off.
  case share(Bool)
  /// Ends the session of the Mac using this one.
  case stop
  /// Stops the sound the Mac using this one hears, until it asks again.
  case stopSound
  /// Opens a Mac on the main window's card, brings the window forward, or switches to it from the Mac open now.
  case open(id: String)
  /// Opens Settings at Sharing, with the code an iPhone or iPad scans to pair.
  case pairCode
  /// Opens Settings.
  case settings
  /// Opens Settings at the Macs.
  case showMacs
  /// Opens Setup.
  case openSetup
  /// Puts away that the Macs paired before must pair again.
  case pairAgainSeen
  /// Checks for a newer Echo.
  case checkUpdates
  /// Quits Echo.
  case quit
  /// Closes the panel.
  case close
}
