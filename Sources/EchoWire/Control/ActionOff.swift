/// A system action the viewer asked for that the shared Mac couldn't carry out, so nothing was posted: its shortcut
/// is off or missing there, its app didn't open, or the shortcuts couldn't be read.
public struct ActionOff: WireMessage {
  static let kind: UInt8 = 23

  /// The action.
  public let action: SystemAction

  /// Says an action couldn't be carried out.
  ///
  /// - Parameter action: The action.
  public init(_ action: SystemAction) {
    self.action = action
  }

  init(from reader: inout ByteReader) throws(WireError) {
    action = try SystemAction(from: &reader)
  }

  func write(to writer: inout ByteWriter) {
    action.write(to: &writer)
  }
}
