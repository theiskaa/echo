/// A command in the menus of the app in front on the shared Mac, one that is on.
public struct MenuCommand: Sendable, Equatable {
  /// The menus it is in, as "File › Export To".
  public let menu: String
  /// Its title.
  public let title: String
  /// Its keys, as a menu writes them: "⇧⌘E"; empty for none.
  public let keys: String

  /// Creates a command, its names cut as they go on the wire.
  ///
  /// - Parameters:
  ///   - menu: The menus it is in.
  ///   - title: Its title.
  ///   - keys: Its keys, as a menu writes them; empty for none.
  public init(menu: String, title: String, keys: String = "") {
    self.menu = WireText.fitted(menu)
    self.title = WireText.fitted(title)
    self.keys = WireText.fitted(keys)
  }

  init(from reader: inout ByteReader) throws(WireError) {
    menu = try reader.text()
    title = try reader.text()
    keys = try reader.text()
  }

  /// The bytes it takes in a message.
  var size: Int {
    1 + menu.utf8.count + 1 + title.utf8.count + 1 + keys.utf8.count
  }

  func write(to writer: inout ByteWriter) {
    writer.text(menu)
    writer.text(title)
    writer.text(keys)
  }
}
