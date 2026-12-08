/// What the viewer shows: which display, or a part of it, at what size in its own pixels.
public struct Viewport: WireMessage {
  static let kind: UInt8 = 8

  /// The display's ID on the shared Mac.
  public var display: UInt32
  /// The picture's width in the viewer's pixels.
  public var width: UInt32
  /// The picture's height in the viewer's pixels.
  public var height: UInt32
  /// The part of the display shown; nil for all of it.
  public var region: Region?

  /// Creates a viewport.
  ///
  /// - Parameters:
  ///   - display: The display's ID on the shared Mac.
  ///   - width: The picture's width in pixels.
  ///   - height: The picture's height in pixels.
  ///   - region: The part of the display shown; nil for all of it.
  public init(display: UInt32, width: UInt32, height: UInt32, region: Region? = nil) {
    self.display = display
    self.width = width
    self.height = height
    self.region = region
  }

  init(from reader: inout ByteReader) throws(WireError) {
    display = try reader.u32()
    width = try reader.u32()
    height = try reader.u32()
    region = try Region.read(from: &reader)
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(display)
    writer.u32(width)
    writer.u32(height)
    Region.write(region, to: &writer)
  }
}
