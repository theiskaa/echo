/// The one quiet line under the pair page's card while no Mac is nearby: that a look is under way, what to do on the
/// other Mac, or why Echo can't look, with at most one link.
public struct NearbyNoteState: Equatable, Sendable {
  /// What the line says.
  public var line: String
  /// Whether a look is under way, which a small spinner shows before the line.
  public var isLooking: Bool
  /// The link at the line's end; nil while a look is under way.
  public var action: NearbyNoteAction?

  /// Creates the note.
  public init(line: String, isLooking: Bool, action: NearbyNoteAction?) {
    self.line = line
    self.isLooking = isLooking
    self.action = action
  }
}
