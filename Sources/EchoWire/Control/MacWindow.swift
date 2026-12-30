/// A window on the shared Mac's screen.
public struct MacWindow: Sendable, Equatable {
  /// Its id there.
  public let id: UInt32
  /// The display it is on, as ``DisplayInfo/id``, so a viewer showing another goes there with it.
  public let display: UInt32
  /// Where it is on that display, cut to its edges.
  public let place: Region
  /// The app it belongs to, by name.
  public let app: String
  /// Its title.
  public let title: String

  /// Creates a window, its names cut as they go on the wire.
  ///
  /// - Parameters:
  ///   - id: Its id on the shared Mac.
  ///   - display: The display it is on.
  ///   - place: Where it is on that display.
  ///   - app: The app it belongs to, by name.
  ///   - title: Its title.
  public init(id: UInt32, display: UInt32, place: Region, app: String, title: String) {
    self.id = id
    self.display = display
    self.place = place
    self.app = WireText.fitted(app)
    self.title = WireText.fitted(title)
  }

  init(from reader: inout ByteReader) throws(WireError) {
    id = try reader.u32()
    display = try reader.u32()
    guard let place = try Region.read(from: &reader) else {
      throw .unknownValue
    }
    self.place = place
    app = try reader.text()
    title = try reader.text()
  }

  /// The bytes it takes in a message.
  var size: Int {
    4 + 4 + 8 + 1 + app.utf8.count + 1 + title.utf8.count
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(id)
    writer.u32(display)
    Region.write(place, to: &writer)
    writer.text(app)
    writer.text(title)
  }
}
