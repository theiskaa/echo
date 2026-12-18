import UniformTypeIdentifiers

/// How an item another app hands over, dragged onto the picture or copied, is taken to go to the Mac: as a file, read
/// as the file the app writes for it; else as a picture, made a PNG. The file is of the type its name's extension says,
/// where the app offers that type; else the first type it offers that is a file, as an app lists its types best first,
/// the original before what is made from it. An item that says it is a file by its place offers its name as plain
/// text too, which is never the file; text otherwise goes only when the item has the name of a file. A link, and the
/// types the table leaves out, never go as a file. Pure, and a table of types, so what a device shows each app offers
/// changes a table, not the rule.
nonisolated enum ItemChoice: Equatable, Sendable {
  /// The file of this type, as the app writes it.
  case file(String)
  /// The picture, made a PNG.
  case picture

  /// Types an app may list first that never go as a file: a Live Photo's bundle, which a Mac would take as a folder,
  /// the picture in it going instead.
  static let passedOver: Set<String> = ["com.apple.live-photo-bundle", "com.apple.live-photo"]

  /// How an item is taken; nil when it is no file and no picture, as a link or a piece of text.
  ///
  /// - Parameters:
  ///   - types: The types it offers, best first, as the app listed them.
  ///   - named: Whether it has the name of a file, as an item from Files or a photo has, and a piece of selected text
  ///     hasn't.
  ///   - ending: The extension of that name, if it has one.
  ///   - loadsPicture: Whether it can be read as a picture.
  /// - Returns: The choice.
  static func of(_ types: [String], named: Bool, ending: String? = nil, loadsPicture: Bool) -> ItemChoice? {
    let known = types.compactMap { UTType($0) }
    // The plain text an item from Files offers beside its place is its name, never its contents: no file at all.
    let placed = types.contains(UTType.fileURL.identifier)
    let files = known.filter { isFile($0) && !(placed && $0 == .utf8PlainText) }
    if let named = ending.flatMap({ UTType(filenameExtension: $0) }),
      let document = files.first(where: { $0.conforms(to: named) })
    {
      return .file(document.identifier)
    }
    let documents = placed ? files.filter { !$0.conforms(to: .plainText) } : files
    if let document = documents.first(where: { named || !$0.conforms(to: .text) }) {
      return .file(document.identifier)
    }
    if named, let text = files.first {
      return .file(text.identifier)
    }
    if loadsPicture || known.contains(where: { $0.conforms(to: .image) }) {
      return .picture
    }
    return nil
  }

  // Whether a type is a file that goes: data or a folder, never a link.
  private static func isFile(_ type: UTType) -> Bool {
    guard !passedOver.contains(type.identifier), type.conforms(to: .data) || type.conforms(to: .directory) else {
      return false
    }
    return !type.conforms(to: .url)
  }
}
