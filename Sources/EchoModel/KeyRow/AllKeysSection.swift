/// A section of the list of every key and command: its title and its keys, in order.
public struct AllKeysSection: Equatable, Sendable, Identifiable {
  /// "Commands".
  public var title: String
  /// Its keys, each as the row shows it, a command's keys with it.
  public var keys: [KeyRowCap]

  /// The section's identity: its title.
  public var id: String {
    title
  }

  /// Creates a section.
  public init(title: String, keys: [KeyRowCap]) {
    self.title = title
    self.keys = keys
  }
}
