import UniformTypeIdentifiers

/// What a copy on this device goes to the Mac as when the person pastes it, by the types its items offer, as a Mac
/// judges its own: files where an item names a file on the device, as a copy in Finder carries the files' names as text
/// too; then text, as a copy with text and a picture, such as cells from a spreadsheet, is pasted as its text; then one
/// picture, as it was copied; then files, where every item is a file or a picture (``ItemChoice``), as several photos
/// are. Anything else doesn't go. Pure, and a table of types, so what a device shows each app copies changes a table,
/// not the rule.
nonisolated enum CopyKind: Equatable, Sendable {
  /// Its text.
  case text
  /// Its one picture, as it was copied.
  case picture
  /// Its items, each as a file.
  case files

  /// Types that mark an item as a file on the device, which goes as one before any text the copy holds.
  static let fileMarkers: Set<String> = [UTType.fileURL.identifier]

  /// What a copy goes as.
  ///
  /// - Parameters:
  ///   - items: The types of each of its items, best first.
  ///   - hasText: Whether it has text.
  /// - Returns: Its kind; nil when it doesn't go, or holds nothing.
  static func of(_ items: [[String]], hasText: Bool) -> CopyKind? {
    if items.contains(where: { !fileMarkers.isDisjoint(with: $0) }) {
      return .files
    }
    if hasText {
      return .text
    }
    if items.count == 1, let types = items.first, types.contains(where: isPicture) {
      return .picture
    }
    let files = items.allSatisfy { ItemChoice.of($0, named: true, loadsPicture: false) != nil }
    return files && !items.isEmpty ? .files : nil
  }

  // Whether a type is a picture's.
  private static func isPicture(_ identifier: String) -> Bool {
    UTType(identifier)?
      .conforms(to: .image) == true
  }
}
