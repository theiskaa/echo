/// What the home on iOS says while this device knows no Mac and no look is under way.
public struct HomeEmptyState: Equatable, Sendable {
  /// "No Macs yet".
  public var title: String
  /// "Add a Mac, and your other Macs on Tailscale show up here too."
  public var detail: String
  /// "Add a Mac", the button under them while the window is one column wide.
  public var add: String

  /// Creates the words.
  public init(title: String, detail: String, add: String) {
    self.title = title
    self.detail = detail
    self.add = add
  }
}
