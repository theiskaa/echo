/// How a drop posted at a point ended: whether it moved the pointer there at all, and whether the place there took the
/// files.
enum DropOutcome: Equatable, Sendable {
  /// Nothing was posted, as its panel never reached the point or it was cut first: the pointer is where it was.
  case notPosted
  /// Its press was posted there, and the place there didn't take the files.
  case refused
  /// Its press was posted there, and the place there took the files.
  case taken
}
