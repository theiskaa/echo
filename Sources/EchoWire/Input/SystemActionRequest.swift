/// The viewer asks the shared Mac to carry out a system action, as one of its trackpad's system gestures or a key
/// standing in for one would there. A Mac viewer never sends it: its own trackpad's gestures stay its own.
public struct SystemActionRequest: WireMessage {
  static let kind: UInt8 = 9

  /// The action.
  public let action: SystemAction
  /// When the viewer sent it, in nanoseconds of its host time: zero until ``InputMessage/stamped(_:)`` stamps it as
  /// it is queued, so the shared Mac can tell input held up by a stall from input sent now.
  public var sent: UInt64 = 0

  /// Asks for an action.
  ///
  /// - Parameter action: The action.
  public init(_ action: SystemAction) {
    self.action = action
  }

  init(from reader: inout ByteReader) throws(WireError) {
    action = try SystemAction(from: &reader)
    sent = try reader.u64()
  }

  func write(to writer: inout ByteWriter) {
    action.write(to: &writer)
    writer.u64(sent)
  }
}
