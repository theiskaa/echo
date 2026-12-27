/// Another account came in front on the shared Mac, where Echo shares only the account in front: said just before the
/// notice that ends the session, so the viewer can say why. A viewer from before drops it, as a kind it doesn't know,
/// and shows that the Mac ended the session.
public struct OtherAccount: WireMessage {
  static let kind: UInt8 = 41

  /// The news.
  public init() {}

  init(from reader: inout ByteReader) throws(WireError) {}

  func write(to writer: inout ByteWriter) {}
}
