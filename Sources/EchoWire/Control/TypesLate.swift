/// The shared Mac's answer to a viewer that wants its focus (``FocusWanted``): while it follows it, typing that waited
/// out a stall is posted where nothing but the viewer's own input moved the focus since it was typed, and dropped
/// elsewhere. One from before says nothing and drops all typing that came late, so a viewer sends it nothing typed
/// after what a stall may have cost, which would go on without what came before it. A viewer from before drops it, as
/// a kind it doesn't know.
public struct TypesLate: WireMessage {
  static let kind: UInt8 = 40

  /// The answer.
  public init() {}

  init(from reader: inout ByteReader) throws(WireError) {}

  func write(to writer: inout ByteWriter) {}
}
