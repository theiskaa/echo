import Foundation

/// Text copied on the viewer and the ⌘V that pastes it, as one: the shared Mac puts the text on its clipboard and posts
/// the key in the same turn, so nothing posted between them, as a paste of files, takes the clipboard first.
public struct PastedText: WireMessage {
  static let kind: UInt8 = 10
  // A key's body: its code, whether it went down, its modifiers and when it was sent.
  private static let keyLength = 12

  /// The text.
  public let text: ClipboardText
  /// The key that pastes it, as the viewer pressed it: V going down with ⌘.
  public var key: Key

  /// Text and the key that pastes it.
  ///
  /// - Parameters:
  ///   - text: The text.
  ///   - key: The key.
  public init(_ text: ClipboardText, key: Key) {
    self.text = text
    self.key = key
  }

  var capacity: Int {
    text.capacity + Self.keyLength
  }

  init(from reader: inout ByteReader) throws(WireError) {
    text = try ClipboardText(from: &reader)
    key = try Key(from: &reader)
  }

  func write(to writer: inout ByteWriter) {
    text.write(to: &writer)
    key.write(to: &writer)
  }
}
