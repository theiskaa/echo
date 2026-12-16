/// How a drop posted at a point ended: whether it moved the pointer there at all, and whether the place there took the
/// files.
enum DropOutcome: Equatable, Sendable {
  /// Nothing was posted, as its panel never reached the point or it was cut first: the pointer is where it was.
  case notPosted
  /// Its press was posted there, and the place there didn't take the files.
  case refused
  /// Its press was posted there, and the place there took the files.
  case taken

  /// How a drop ended, from whether its press was made and posted and whether its drag ended taken.
  ///
  /// - Parameters:
  ///   - pressed: Whether its press was made and posted.
  ///   - taken: Whether the place there took the files; nil when its drag never began or never ended.
  init(pressed: Bool, taken: Bool?) {
    guard pressed else {
      self = .notPosted
      return
    }
    self = taken == true ? .taken : .refused
  }
}
