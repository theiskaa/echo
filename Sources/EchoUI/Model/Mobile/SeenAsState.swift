/// The line under the scan card on the page for adding a Mac, until this device first pairs: what the Mac will see it
/// as, and Change, which opens Settings where its name is typed.
public struct SeenAsState: Equatable, Sendable {
  /// "Your Mac will see this iPhone as".
  public var lead: String
  /// The device's name, as typed or as its kind names it.
  public var name: String
  /// "Change".
  public var change: String

  /// Creates the line.
  public init(lead: String, name: String, change: String) {
    self.lead = lead
    self.name = name
    self.change = change
  }
}
