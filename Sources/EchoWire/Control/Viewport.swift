/// What the viewer shows: which display, or a part of it, at what size in its own pixels, numbered so the start that
/// answers it says so.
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
  /// Which of the viewer's viewports this is in its session: each new one is numbered higher than the one before, and
  /// one sent again keeps its number. The session numbers it as it takes it; 0 until then.
  public var ask: UInt32

  /// Creates a viewport.
  ///
  /// - Parameters:
  ///   - display: The display's ID on the shared Mac.
  ///   - width: The picture's width in pixels.
  ///   - height: The picture's height in pixels.
  ///   - region: The part of the display shown; nil for all of it.
  ///   - ask: Its number in the session; 0 for one the session numbers as it takes it.
  public init(display: UInt32, width: UInt32, height: UInt32, region: Region? = nil, ask: UInt32 = 0) {
    self.display = display
    self.width = width
    self.height = height
    self.region = region
    self.ask = ask
  }

  init(from reader: inout ByteReader) throws(WireError) {
    display = try reader.u32()
    width = try reader.u32()
    height = try reader.u32()
    region = try Region.read(from: &reader)
    ask = try reader.u32()
  }

  func write(to writer: inout ByteWriter) {
    writer.u32(display)
    writer.u32(width)
    writer.u32(height)
    Region.write(region, to: &writer)
    writer.u32(ask)
  }
}
