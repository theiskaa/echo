/// Where a window the viewer opened (``OpenThing``) stands on the shared Mac once it did, so the viewer's picture goes
/// to where it is rather than where it was listed.
public struct WindowPlaced: WireMessage {
  static let kind: UInt8 = 50

  /// The window, as ``MacWindow/id``.
  public let window: UInt32
  /// The display most of it is on, as ``DisplayInfo/id``.
  public let display: UInt32
  /// Where it is on that display, cut to its edges.
  public let place: Region

  /// Creates the word.
  ///
  /// - Parameters:
  ///   - window: The window's id.
  ///   - display: The display most of it is on.
  ///   - place: Where it is on that display.
  public init(window: UInt32, display: UInt32, place: Region) {
    self.window = window
    self.display = display
    self.place = place
  }

  init(from reader: inout ByteReader) throws(WireError) {
    window = try reader.u32()
    display = try reader.u32()
    guard let place = try Region.read(from: &reader) else {
      throw .unknownValue
    }
    self.place = place
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(window)
    writer.u32(display)
    Region.write(place, to: &writer)
  }
}
