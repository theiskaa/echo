/// Whether this viewer may unlock the shared Mac from its lock screen now: sent while the screen of the account in
/// front is locked, once the person there allowed this device to unlock it, and again whenever that changes. The viewer
/// may then send the password, whole, in one unlock message (``UnlockText``); keys and text are still dropped there.
/// Never for another account in front. An unlock notice ends it. A viewer from before drops it, as a kind it doesn't
/// know.
public struct MayUnlock: WireMessage {
  static let kind: UInt8 = 38

  /// Whether it may.
  public let allowed: Bool

  /// Says whether the viewer may unlock the shared Mac now.
  ///
  /// - Parameter allowed: Whether it may.
  public init(allowed: Bool) {
    self.allowed = allowed
  }

  init(from reader: inout ByteReader) throws(WireError) {
    allowed = try reader.flag()
  }

  func write(to writer: inout ByteWriter) {
    writer.flag(allowed)
  }
}
