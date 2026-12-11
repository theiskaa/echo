import EchoLink

/// Where connecting to a Mac has got to.
public enum ViewerState: Equatable, Sendable {
  /// Reaching the Mac.
  case connecting
  /// Pairing: the person compares this code with the one the other Mac shows.
  case comparing(PairingCode)
  /// Pairing by the code scanned off the other Mac: its proof is sent, and the person there is asked to allow it,
  /// with nothing to compare.
  case asking
  /// Connected.
  case connected(Watching)
}
