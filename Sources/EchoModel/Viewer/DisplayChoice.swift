/// One of the other Mac's displays to choose from.
public struct DisplayChoice: Equatable, Sendable, Identifiable {
  /// Its id on that Mac, which a choice of it names.
  public let id: UInt32
  /// Its name, unlike any other display's there.
  public let name: String

  /// Creates the choice.
  public init(id: UInt32, name: String) {
    self.id = id
    self.name = name
  }
}
