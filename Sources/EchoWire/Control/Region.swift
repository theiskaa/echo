/// A part of the shown display, which a viewer shows on its own, as a phone zoomed in to read sharp, captured at the
/// part's own size: as fractions of the display like a pointer's position, from the top left, at 0 to 65,535 across and
/// down, with a width and height that reach at most the far edges.
public struct Region: Sendable, Hashable {
  /// Its left edge, across the display.
  public let x: UInt16
  /// Its top edge, down the display.
  public let y: UInt16
  /// Its width, as a fraction of the display's.
  public let width: UInt16
  /// Its height, as a fraction of the display's.
  public let height: UInt16

  /// Creates a region; nil for a zero width or height, or one that goes past the display's far edges.
  ///
  /// - Parameters:
  ///   - x: Its left edge.
  ///   - y: Its top edge.
  ///   - width: Its width.
  ///   - height: Its height.
  public init?(x: UInt16, y: UInt16, width: UInt16, height: UInt16) {
    guard width > 0, height > 0, Int(x) + Int(width) <= Int(UInt16.max), Int(y) + Int(height) <= Int(UInt16.max)
    else {
      return nil
    }
    self.x = x
    self.y = y
    self.width = width
    self.height = height
  }

  /// Reads a region's four fields, where all zero is none.
  static func read(from reader: inout ByteReader) throws(WireError) -> Region? {
    let x = try reader.u16()
    let y = try reader.u16()
    let width = try reader.u16()
    let height = try reader.u16()
    guard x != 0 || y != 0 || width != 0 || height != 0 else {
      return nil
    }
    guard let region = Region(x: x, y: y, width: width, height: height) else {
      throw .unknownValue
    }
    return region
  }

  /// Writes a region's four fields, all zero for none.
  static func write(_ region: Region?, to writer: inout ByteWriter) {
    writer.u16(region?.x ?? 0)
    writer.u16(region?.y ?? 0)
    writer.u16(region?.width ?? 0)
    writer.u16(region?.height ?? 0)
  }
}
