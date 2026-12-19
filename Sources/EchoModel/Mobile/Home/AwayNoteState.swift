/// What a Mac's page says under its button while the Mac is out of reach and no way to it away from its network is
/// kept: how to get one, over the button that shows the page for adding a Mac.
public struct AwayNoteState: Equatable, Sendable {
  /// How the Mac is reached away from its network, and what to do so it can be.
  public var text: String
  /// "Add by Name", which shows the page for adding a Mac.
  public var addByName: String

  /// Creates the note.
  public init(text: String, addByName: String) {
    self.text = text
    self.addByName = addByName
  }
}
