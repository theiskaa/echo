/// That Local Network is off for Echo on iOS, so it can find and reach no Mac on this network, with the button that
/// opens Echo's page in the system's Settings: on the home, on a Mac's page and on the page for adding a Mac.
public struct LocalNetworkNoteState: Equatable, Sendable {
  /// "Local Network is off for Echo, so it can't find devices on this network.".
  public var text: String
  /// "Open Settings".
  public var openSettings: String
  /// Whether its button is the one thing to do, drawn blue: where nothing else there reaches the Mac until it is on.
  public var isPrimary: Bool

  /// Creates the note.
  public init(text: String, openSettings: String, isPrimary: Bool = false) {
    self.text = text
    self.openSettings = openSettings
    self.isPrimary = isPrimary
  }
}
