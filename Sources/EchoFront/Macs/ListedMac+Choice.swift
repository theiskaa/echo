import EchoLink

extension ListedMac {
  /// What the main window keeps the Mac chosen by, when it was last opened, and the name and icon chosen for it: the
  /// key it was paired with, the same wherever a look finds it, else its address.
  package var choiceID: String {
    Self.choiceID(key: pairedKey, address: id)
  }

  /// The id of a Mac paired with `key`, else found at `address`.
  ///
  /// - Parameters:
  ///   - key: The key it was paired with, if it was.
  ///   - address: Where it was found.
  /// - Returns: The id.
  package static func choiceID(key: KeyHash?, address: String) -> String {
    key.map(choiceID(key:)) ?? address
  }

  /// The id of a Mac paired with `key`, wherever it is found.
  ///
  /// - Parameter key: The key it was paired with.
  /// - Returns: The id.
  package static func choiceID(key: KeyHash) -> String {
    keyed + key.bytes.base64EncodedString()
  }

  /// Whether an id is a Mac's by the key it was paired with, rather than by its address.
  ///
  /// - Parameter choiceID: The id.
  /// - Returns: Whether it is.
  package static func isKeyed(_ choiceID: String) -> Bool {
    choiceID.hasPrefix(keyed)
  }

  // What an id by key begins with, as no address does.
  private static let keyed = "key "
}
