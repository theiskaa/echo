/// Where the shared Mac's focus is, for a viewer showing a part of its display, as a phone zoomed in to read sharp,
/// which follows the caret: the focused window, and the caret in it, as parts of the shown display. Rectangles only,
/// never text.
public struct Focus: WireMessage {
  static let kind: UInt8 = 22

  /// The focused window; nil when unknown or on another display.
  public let window: Region?
  /// The caret; nil when unknown or on another display.
  public let caret: Region?

  /// Creates the message.
  ///
  /// - Parameters:
  ///   - window: The focused window, or nil.
  ///   - caret: The caret, or nil.
  public init(window: Region?, caret: Region?) {
    self.window = window
    self.caret = caret
  }

  init(from reader: inout ByteReader) throws(WireError) {
    window = try Region.read(from: &reader)
    caret = try Region.read(from: &reader)
  }

  func write(to writer: inout ByteWriter) {
    Region.write(window, to: &writer)
    Region.write(caret, to: &writer)
  }
}
