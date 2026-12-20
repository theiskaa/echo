import Foundation

/// Text copied on the viewer and the ⌘V that pastes it, as one: the shared Mac puts the text on its clipboard and posts
/// the key in the same turn, so nothing posted between them, as a paste of files, takes the clipboard first.
public struct PastedText: WireMessage {
  static let kind: UInt8 = 10
  // A key's body: its code, whether it went down, its modifiers and when it was sent.
  private static let keyLength = 12

  /// The text.
  public let text: ClipboardText
  /// The key that pastes it, as the viewer pressed it: V going down with ⌘. Only its send time changes once made
  /// (``InputMessage/stamped(_:)``).
  public internal(set) var key: Key

  /// Text and the key that pastes it; nil unless the key goes down with ⌘, which a key of a paste always does.
  ///
  /// - Parameters:
  ///   - text: The text.
  ///   - key: The key.
  public init?(_ text: ClipboardText, key: Key) {
    guard Self.pastes(key) else {
      return nil
    }
    self.text = text
    self.key = key
  }

  var capacity: Int {
    text.capacity + Self.keyLength
  }

  init(from reader: inout ByteReader) throws(WireError) {
    text = try ClipboardText(from: &reader)
    key = try Key(from: &reader)
    guard Self.pastes(key) else {
      throw .unknownValue
    }
  }

  func write(to writer: inout ByteWriter) {
    text.write(to: &writer)
    key.write(to: &writer)
  }

  // Whether a key may paste: going down, with ⌘. Which key is V depends on the layout, so any key may.
  private static func pastes(_ key: Key) -> Bool {
    key.down && key.modifiers.contains(.command)
  }
}
