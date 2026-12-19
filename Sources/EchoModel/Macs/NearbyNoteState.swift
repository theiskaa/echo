/// What the pair page says while no Mac is nearby: a title, what to do on the other Mac, and the buttons that lead on.
public struct NearbyNoteState: Equatable, Sendable {
  /// "No Macs nearby", "Looking for Macs…".
  public var title: String
  /// What to do on the other Mac.
  public var detail: String
  /// "Open Setup".
  public var openSetup: String
  /// "Look Again"; nil while a look is under way, or when a look can't help, as when this Mac's key couldn't be read.
  public var lookAgain: String?

  /// Creates the note.
  public init(title: String, detail: String, openSetup: String, lookAgain: String?) {
    self.title = title
    self.detail = detail
    self.openSetup = openSetup
    self.lookAgain = lookAgain
  }
}
