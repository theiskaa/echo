/// That Local Network is off for Echo on iOS, so it can find and reach no Mac on this network, with the button that
/// opens Echo's page in the system's Settings: on the home, on a Mac's page and on the page for adding a Mac.
public struct LocalNetworkNoteState: Equatable, Sendable {
  /// "Local Network is off for Echo, so it can't find devices on this network.".
  public var text: String
  /// "Open Settings".
  public var openSettings: String

  /// Creates the note.
  public init(text: String, openSettings: String) {
    self.text = text
    self.openSettings = openSettings
  }
}
