/// What a Mac's page says under its button while the Mac is out of reach and no way to it away from its network is
/// kept: what it takes, beside the button that shows the page for adding a Mac.
public struct AwayNoteState: Equatable, Sendable {
  /// "Away from home?".
  public var title: String
  /// "Needs Tailscale on both".
  public var detail: String
  /// "Add by Name", which shows the page for adding a Mac.
  public var addByName: String

  /// Creates the note.
  public init(title: String, detail: String, addByName: String) {
    self.title = title
    self.detail = detail
    self.addByName = addByName
  }
}
