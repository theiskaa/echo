import Foundation

/// Text the viewer typed as text rather than as keys, from a soft keyboard, dictation or an input method: committed
/// characters only. Return, Tab and Delete go as keys, so none of the controls may be in it. Nothing that describes,
/// reflects or dumps it, or a message that carries it, shows the text, so it can't reach a log.
public struct TypedText: WireMessage, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable {
  static let kind: UInt8 = 8
  /// The most text in one message, in bytes of UTF-8; longer text goes as several.
  public static let longest = 4096
  private static let firstAllowed: UInt32 = 0x20
  private static let deleteAndC1: ClosedRange<UInt32> = 0x7F...0x9F

  /// The text.
  public let text: String
  /// When the viewer sent it, in nanoseconds of its host time: zero until ``InputMessage/stamped(_:)`` stamps it as
  /// it is queued, so the shared Mac can tell input held up by a stall from input sent now.
  public var sent: UInt64 = 0

  /// Text to send; nil when it is empty, longer than ``longest``, or holds a control character.
  public init?(_ text: String) {
    guard Self.isAllowed(text) else {
      return nil
    }
    self.text = text
  }

  /// That it is typed text, and nothing of it.
  public var description: String {
    "typed text"
  }

  /// That it is typed text, and nothing of it.
  public var debugDescription: String {
    description
  }

  /// A mirror with nothing in it.
  public var customMirror: Mirror {
    Mirror(self, children: [:])
  }

  var capacity: Int {
    Framing.headerSize + 2 + text.utf8.count + 8
  }

  init(from reader: inout ByteReader) throws(WireError) {
    let length = Int(try reader.u16())
    guard length <= Self.longest else {
      throw .tooLong(length)
    }
    guard let text = String(validating: try reader.bytes(length), as: UTF8.self), Self.isAllowed(text) else {
      throw length == 0 ? .unknownValue : .notText
    }
    self.text = text
    sent = try reader.u64()
  }

  func write(to writer: inout ByteWriter) {
    writer.u16(UInt16(text.utf8.count))
    writer.utf8(text)
    writer.u64(sent)
  }

  // Joiners and direction marks are allowed: emoji sequences need the one, Arabic and Hebrew the other, and typed text
  // is never shown by Echo, only typed where a keyboard's characters go.
  private static func isAllowed(_ text: String) -> Bool {
    !text.isEmpty && text.utf8.count <= longest
      && text.unicodeScalars.allSatisfy { $0.value >= firstAllowed && !deleteAndC1.contains($0.value) }
  }
}
