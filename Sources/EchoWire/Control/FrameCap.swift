/// The most new pictures a second the viewer asks for, as when its device runs hot or the person asked for less data.
/// Every session starts at ``sixty``, which is no cap at all.
public enum FrameCap: UInt8, WireMessage {
  /// At most 15 a second.
  case fifteen = 15
  /// At most 30 a second.
  case thirty = 30
  /// At most 60 a second, as the shared Mac captures anyway.
  case sixty = 60

  static let kind: UInt8 = 21
}
