/// Where this device's output stood as the person pressed Sound, read as they pressed: what tells, later, whether that
/// output went away since, as headphones taken out do, so a press never goes on to play from the speaker beside the
/// person. A move to another output while the one pressed on is still there isn't its going, as a speaker playing
/// goes on to it.
struct OutputMark: Sendable, Equatable {
  /// How many times the output had gone away by then, where an audio session counts it; 0 where none does.
  let losses: UInt64
  /// The output device then, where the device names one and it was there; nil otherwise.
  let device: UInt32?

  /// A mark of the output as it stands.
  ///
  /// - Parameters:
  ///   - losses: How many times the output had gone away.
  ///   - device: The output device, if it was there.
  init(losses: UInt64 = 0, device: UInt32? = nil) {
    self.losses = losses
    self.device = device
  }

  /// Whether the output went away since: more losses counted, or the device it was no longer there, whatever order the
  /// notices of either came in.
  ///
  /// - Parameters:
  ///   - losses: How many times it has gone away now.
  ///   - isThere: Whether a device is there now.
  /// - Returns: Whether it went.
  func gone(losses: UInt64, isThere: (UInt32) -> Bool) -> Bool {
    losses > self.losses || device.map { !isThere($0) } == true
  }
}
