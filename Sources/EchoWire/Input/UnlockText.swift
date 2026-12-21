/// The password typed for the shared Mac's lock screen, by a viewer it told it may unlock it (control 38). The shared
/// Mac types it there with Return only while that lock screen still stands and the viewer still may, and drops it
/// otherwise, so it never reaches an app on a Mac unlocked meanwhile. Its body is typed text's.
public struct UnlockText: WireMessage {
  static let kind: UInt8 = 11

  /// The password, with when the viewer sent it.
  public var typed: TypedText

  /// A password to send; nil when typed text couldn't carry it.
  public init?(_ password: String) {
    guard let typed = TypedText(password) else {
      return nil
    }
    self.typed = typed
  }

  var capacity: Int {
    typed.capacity
  }

  init(from reader: inout ByteReader) throws(WireError) {
    typed = try TypedText(from: &reader)
  }

  func write(to writer: inout ByteWriter) {
    typed.write(to: &writer)
  }
}
