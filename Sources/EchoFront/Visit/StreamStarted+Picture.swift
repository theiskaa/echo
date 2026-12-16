import EchoWire

extension StreamStarted {
  /// Whether it starts the same picture as `other`, whichever viewport each answers: a start the Mac made again for the
  /// same display, size and part, as for a viewport told again, needs no placing again.
  ///
  /// - Parameter other: The other start; nil for none.
  /// - Returns: Whether it does.
  package func startsSamePicture(as other: StreamStarted?) -> Bool {
    guard var other else {
      return false
    }
    other.answers = answers
    return self == other
  }
}
