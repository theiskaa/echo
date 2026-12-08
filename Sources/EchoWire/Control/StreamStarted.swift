/// The picture the shared Mac now sends: frames with this generation are this display, or this part of it, at this
/// size.
public struct StreamStarted: WireMessage {
  static let kind: UInt8 = 9

  /// Grows with each change of display, part or size.
  public var generation: UInt32
  /// The display's ID on the shared Mac.
  public var display: UInt32
  /// The frames' width in pixels.
  public var width: UInt32
  /// The frames' height in pixels.
  public var height: UInt32
  /// The part of the display the frames show; nil for all of it.
  public var region: Region?

  /// Creates the announcement.
  ///
  /// - Parameters:
  ///   - generation: Grows with each change.
  ///   - display: The display's ID.
  ///   - width: The frames' width in pixels.
  ///   - height: The frames' height in pixels.
  ///   - region: The part of the display shown; nil for all of it.
  public init(generation: UInt32, display: UInt32, width: UInt32, height: UInt32, region: Region? = nil) {
    self.generation = generation
    self.display = display
    self.width = width
    self.height = height
    self.region = region
  }

  init(from reader: inout ByteReader) throws(WireError) {
    generation = try reader.u32()
    display = try reader.u32()
    width = try reader.u32()
    height = try reader.u32()
    region = try Region.read(from: &reader)
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(generation)
    writer.u32(display)
    writer.u32(width)
    writer.u32(height)
    Region.write(region, to: &writer)
  }
}
