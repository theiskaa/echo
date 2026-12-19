/// The menu of a paired Mac's row on the home on iOS, which opens as the row is held: Rename…, which opens the editor
/// of the Mac's name and icon by the row, Details, which shows its page, and Forget, which asks first.
public struct MacRowMenuState: Equatable, Sendable {
  /// "Rename…".
  public var rename: String
  /// "Details".
  public var details: String
  /// "Forget", in the menu and in the question it asks first.
  public var forget: String
  /// The paired Macs as Forget asks about them, by their rows' ids; a row with none here has no menu.
  public var macs: [String: RememberedMac]

  /// Creates the menu.
  public init(rename: String, details: String, forget: String, macs: [String: RememberedMac]) {
    self.rename = rename
    self.details = details
    self.forget = forget
    self.macs = macs
  }
}
