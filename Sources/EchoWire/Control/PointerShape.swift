/// The shape of the shared Mac's pointer, for a viewer that may control it and draws its own: one of AppKit's named
/// cursors. An app's own cursor goes as the arrow.
public enum PointerShape: UInt8, WireMessage {
  /// The arrow.
  case arrow = 1
  /// The I-beam over text.
  case iBeam = 2
  /// The pointing hand over a link.
  case pointingHand = 3
  /// The open hand, over something that can be dragged.
  case openHand = 4
  /// The closed hand, dragging.
  case closedHand = 5
  /// The crosshair.
  case crosshair = 6
  /// Not allowed.
  case notAllowed = 7
  /// Resizing left and right.
  case resizeLeftRight = 8
  /// Resizing up and down.
  case resizeUpDown = 9
  /// Resizing from the top left to the bottom right.
  case resizeTopLeftBottomRight = 10
  /// Resizing from the top right to the bottom left.
  case resizeTopRightBottomLeft = 11
  /// Zooming in.
  case zoomIn = 12
  /// Zooming out.
  case zoomOut = 13
  /// A drag that copies.
  case copy = 14
  /// A drag that makes a link.
  case link = 15
  /// A contextual menu.
  case contextualMenu = 16

  static let kind: UInt8 = 15

  init(from reader: inout ByteReader) throws(WireError) {
    guard let shape = PointerShape(rawValue: try reader.u8()) else {
      throw .unknownValue
    }
    self = shape
  }

  func write(to writer: inout ByteWriter) {
    writer.u8(rawValue)
  }
}
