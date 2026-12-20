/// The list of every key and command, open from All Keys at the end of the shortcut keys: the person's favorites first,
/// then the Mac's commands, the Mac's own keys, the keys that move through a document and the F-keys, each a tap that
/// sends it, and Customize Keys at its foot. Holding a key adds it to the favorites or takes it off them.
public struct AllKeysState: Equatable, Sendable {
  /// "All Keys".
  public var title: String
  /// Its sections, in order.
  public var sections: [AllKeysSection]
  /// The favorites, which More swaps into the row.
  public var favorites: [KeyRowKey]
  /// "Add to Favorites".
  public var addFavorite: String
  /// "Remove from Favorites".
  public var removeFavorite: String
  /// "Customize Keys…".
  public var customize: String
  /// "Done".
  public var done: String

  /// Creates the list.
  public init(
    title: String,
    sections: [AllKeysSection],
    favorites: [KeyRowKey],
    addFavorite: String,
    removeFavorite: String,
    customize: String,
    done: String
  ) {
    self.title = title
    self.sections = sections
    self.favorites = favorites
    self.addFavorite = addFavorite
    self.removeFavorite = removeFavorite
    self.customize = customize
    self.done = done
  }
}
