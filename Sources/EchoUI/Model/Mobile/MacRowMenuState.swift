/// The menu of a paired Mac's row in the sidebar on iOS, which opens as the row is held: Rename…, which opens the
/// editor of the Mac's name and icon beside the row, and Forget, which asks first.
public struct MacRowMenuState: Equatable, Sendable {
  /// "Rename…".
  public var rename: String
  /// "Forget", in the menu and in the question it asks first.
  public var forget: String
  /// The paired Macs as Forget asks about them, by their rows' ids; a row with none here has no menu.
  public var macs: [String: RememberedMac]

  /// Creates the menu.
  public init(rename: String, forget: String, macs: [String: RememberedMac]) {
    self.rename = rename
    self.forget = forget
    self.macs = macs
  }
}
