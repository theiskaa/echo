/// A visit come back to after longer away than a drop is waited out: for how long, and whether control was given back
/// for it, which the picture's pad says while the link is made again, and the note once the picture is back.
nonisolated struct AwayReturn: Equatable {
  /// The visit's serial, as only that visit says it.
  let serial: Int
  /// The whole minutes away: two at the least (``SceneRule/lasting``).
  let minutes: Int
  /// Whether the person controlled the Mac as they left, and watches it now.
  let gaveBack: Bool
  /// Whether the picture is back, after which a drop is a drop like any other.
  var isBack = false

  private static let minute: Int64 = 60

  /// Creates the return.
  ///
  /// - Parameters:
  ///   - serial: The visit's serial.
  ///   - away: How long this device was away.
  ///   - gaveBack: Whether control was given back.
  init(serial: Int, away: Duration, gaveBack: Bool) {
    self.serial = serial
    self.minutes = Int(away.components.seconds / Self.minute)
    self.gaveBack = gaveBack
  }
}
