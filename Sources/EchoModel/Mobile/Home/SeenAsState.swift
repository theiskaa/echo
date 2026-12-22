/// The row on the page for adding a Mac, until this device first pairs: what Macs will see it as. A tap opens Settings
/// where its name is typed.
public struct SeenAsState: Equatable, Sendable {
  /// "This iPhone's name".
  public var title: String
  /// The device's name, as typed or as its kind names it.
  public var name: String

  /// Creates the row.
  public init(title: String, name: String) {
    self.title = title
    self.name = name
  }
}
