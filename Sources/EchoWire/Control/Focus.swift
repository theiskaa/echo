/// Where the shared Mac's focus is, for a viewer that may control it: the focused window, and the caret in it, as parts
/// of the shown display, for one showing a part of it, as a phone zoomed in to read sharp, which follows the caret;
/// whether what has focus takes typing, for one whose on-screen keyboard follows the Mac's text fields; and the turn,
/// which says focus was newly placed. Rectangles and the field's kind only, never text.
public struct Focus: WireMessage {
  static let kind: UInt8 = 22

  /// Whether what has focus takes typing, as the shared Mac judges it from the element's role, never its text.
  public enum Field: UInt8, Sendable {
    /// The app won't say, or didn't answer.
    case unknown = 0
    /// What has focus takes no typing.
    case notText = 1
    /// A text field, a text area, or text a web page lets the person edit.
    case text = 2
    /// A password field.
    case secret = 3
  }

  /// The focused window; nil when unknown or on another display.
  public let window: Region?
  /// The caret; nil when unknown or on another display.
  public let caret: Region?
  /// Whether what has focus takes typing.
  public let field: Field
  /// Counts each time focus is newly placed, from 0 in each session and round past 255; another turn than the last
  /// says it was, never how often.
  public let turn: UInt8

  /// Creates the message.
  ///
  /// - Parameters:
  ///   - window: The focused window, or nil.
  ///   - caret: The caret, or nil.
  ///   - field: Whether what has focus takes typing; unknown unless said.
  ///   - turn: The turn; 0 unless said.
  public init(window: Region?, caret: Region?, field: Field = .unknown, turn: UInt8 = 0) {
    self.window = window
    self.caret = caret
    self.field = field
    self.turn = turn
  }

  init(from reader: inout ByteReader) throws(WireError) {
    window = try Region.read(from: &reader)
    caret = try Region.read(from: &reader)
    guard let field = Field(rawValue: try reader.u8()) else {
      throw .unknownValue
    }
    self.field = field
    turn = try reader.u8()
  }

  func write(to writer: inout ByteWriter) {
    Region.write(window, to: &writer)
    Region.write(caret, to: &writer)
    writer.u8(field.rawValue)
    writer.u8(turn)
  }
}
