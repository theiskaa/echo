/// The menu of a paired Mac's row on the home on iOS, which opens as the row is held: Take Control, on a Mac
/// a tap would open to watch, Rename…, which opens the editor of the Mac's name and icon by the row, Details, which
/// shows its page, and Forget, which asks first.
public struct MacRowMenuState: Equatable, Sendable {
  /// "Take Control".
  public var openControlling: String
  /// The Macs it is offered on, by their rows' ids; none where every Mac opens controlled.
  public var controllable: Set<String>
  /// "Rename…".
  public var rename: String
  /// "Details".
  public var details: String
  /// Forget for each paired Mac, by its row's id; a row with none here has no menu.
  public var forgets: [String: MacForgetState]

  /// Creates the menu.
  public init(
    openControlling: String,
    controllable: Set<String>,
    rename: String,
    details: String,
    forgets: [String: MacForgetState]
  ) {
    self.openControlling = openControlling
    self.controllable = controllable
    self.rename = rename
    self.details = details
    self.forgets = forgets
  }
}
