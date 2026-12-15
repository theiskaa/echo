import EchoWire

/// What comes from the other Mac by itself after a let go, up to ``BringRule/most``, as the device it comes to has room
/// for it: a Mac takes files or a picture, as either goes on its clipboard and is pasted; an iPhone or iPad takes a
/// picture alone, onto its clipboard, and asks before files, which want a place the person chooses.
public enum BringAlone: Equatable, Sendable {
  /// Files or a picture.
  case anything
  /// A picture alone: files wait for Bring.
  case picture

  /// Whether what the other Mac offers for `purpose` may come by itself.
  ///
  /// - Parameter purpose: What the offer is for.
  /// - Returns: Whether it may.
  func takes(_ purpose: FilePurpose) -> Bool {
    switch self {
    case .anything: true
    case .picture: purpose == .pastedPicture
    }
  }
}
